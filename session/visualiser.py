#!/usr/bin/env python3
"""Sends the loudness of 64 frequency bands to the Visual Bricks widget while a media player is playing.

It listens to what the speakers play, never to a microphone, and stores nothing. When nothing is
playing, no audio is captured at all.
"""
import math
import os
import signal

import gi
gi.require_version('Gst', '1.0')
from gi.repository import Gio, GLib, GLibUnix, Gst

NAME, PATH = 'local.brickbybrick.Visualiser', '/Visualiser'
PLAYER, PLAYER_PATH = 'org.mpris.MediaPlayer2', '/org/mpris/MediaPlayer2'
BANDS, RATE, BINS, FLOOR = 64, 44100, 1024, -80
LOW, HIGH = 45, 14000

edges = [LOW * (HIGH / LOW) ** (i / BANDS) * 2 * BINS / RATE for i in range(BANDS + 1)]  # in spectrum bins


class Visualiser:
    def __init__(self):
        self.bus = Gio.bus_get_sync(Gio.BusType.SESSION)
        Gio.bus_own_name_on_connection(self.bus, NAME, Gio.BusNameOwnerFlags.NONE, None, lambda *_: loop.quit())
        self.playing, self.pipeline = set(), None
        self.levels, self.peak = [0.0] * BANDS, 20.0
        self.bus.signal_subscribe(None, 'org.freedesktop.DBus.Properties', 'PropertiesChanged', PLAYER_PATH,
                                  PLAYER + '.Player', Gio.DBusSignalFlags.NONE, self.player_changed)
        self.bus.signal_subscribe('org.freedesktop.DBus', 'org.freedesktop.DBus', 'NameOwnerChanged', None, PLAYER,
                                  Gio.DBusSignalFlags.MATCH_ARG0_NAMESPACE, self.player_came_or_went)
        for name in self.call('org.freedesktop.DBus', '/', 'org.freedesktop.DBus', 'ListNames', None)[0]:
            if name.startswith(PLAYER + '.'):
                self.ask(self.call('org.freedesktop.DBus', '/', 'org.freedesktop.DBus', 'GetNameOwner', GLib.Variant('(s)', (name,)))[0])

    def call(self, name, path, interface, method, arguments):
        return self.bus.call_sync(name, path, interface, method, arguments, None, Gio.DBusCallFlags.NONE, 2000, None).unpack()

    def ask(self, owner):
        def answered(bus, result):
            try:
                self.set_playing(owner, bus.call_finish(result).unpack()[0] == 'Playing')
            except GLib.Error:
                self.set_playing(owner, False)
        self.bus.call(owner, PLAYER_PATH, 'org.freedesktop.DBus.Properties', 'Get',
                      GLib.Variant('(ss)', (PLAYER + '.Player', 'PlaybackStatus')), None, Gio.DBusCallFlags.NONE, 2000, None, answered)

    def player_changed(self, _bus, sender, _path, _interface, _signal, arguments):
        status = arguments.unpack()[1].get('PlaybackStatus')
        if status is not None:
            self.set_playing(sender, status == 'Playing')

    def player_came_or_went(self, _bus, _sender, _path, _interface, _signal, arguments):
        _name, old, new = arguments.unpack()
        if old:
            self.set_playing(old, False)
        if new:
            self.ask(new)

    def set_playing(self, owner, playing):
        (self.playing.add if playing else self.playing.discard)(owner)
        if self.playing and not self.pipeline:
            self.start()
        elif not self.playing and self.pipeline:
            self.stop()

    def start(self):
        target = os.environ.get('VISUALISER_TARGET')  # for tests: listen to this output only
        self.pipeline = Gst.parse_launch(
            'pipewiresrc name=source client-name="Brick by Brick visualiser" ! audioconvert ! audioresample '
            f'! audio/x-raw,format=F32LE,channels=1,rate={RATE} ! queue leaky=downstream max-size-time=100000000 '
            f'! spectrum bands={BINS} threshold={FLOOR} interval=40000000 ! fakesink sync=false')
        source = self.pipeline.get_by_name('source')
        properties = Gst.Structure.new_empty('props')
        for key, value in {'stream.capture.sink': 'true', 'node.passive': 'true', 'node.name': 'brick-by-brick-visualiser',
                           'media.name': 'Speaker levels'}.items():
            properties.set_value(key, value)
        source.set_property('stream-properties', properties)
        if target:
            source.set_property('target-object', target)
        bus = self.pipeline.get_bus()
        bus.add_signal_watch()
        bus.connect('message::element', self.measured)
        bus.connect('message::error', self.failed)
        self.pipeline.set_state(Gst.State.PLAYING)

    def stop(self):
        self.pipeline.get_bus().remove_signal_watch()
        self.pipeline.set_state(Gst.State.NULL)
        self.pipeline = None
        self.levels = [0.0] * BANDS
        self.send()

    def failed(self, _bus, message):
        print('audio:', message.parse_error()[0].message, flush=True)
        self.stop()
        GLib.timeout_add_seconds(5, lambda: self.start() if self.playing and not self.pipeline else None)

    def measured(self, _bus, message):
        data = message.get_structure()
        if data.get_name() != 'spectrum':
            return
        text = data.to_string()
        start = text.index('{', text.index('magnitude')) + 1
        spectrum = [float(v.rpartition(')')[2]) - FLOOR for v in text[start:text.index('}', start)].split(',')]
        now = []
        for low, high in zip(edges, edges[1:]):
            first, last = int(low), int(high)
            if last - first > 1:
                value = max(spectrum[first:last])
            else:  # deep bands are narrower than a bin: blend the neighbours
                middle = (low + high) / 2
                at = int(middle)
                value = spectrum[at] + (spectrum[at + 1] - spectrum[at]) * (middle - at)
            now.append(value + 26 * len(now) / BANDS if value > 1 else 0)  # treble is quieter by nature: up to +26 dB
        self.peak = max(max(now), self.peak * 0.997, 20)  # adapts to quiet and loud music
        for i, value in enumerate(now):
            level = max(0.0, (value / self.peak - 0.35) / 0.65)
            old = self.levels[i]
            self.levels[i] = old + (level - old) * 0.7 if level > old else max(level, old - 0.07)  # fast up, slow down
        self.send()

    def send(self):
        text = ''.join(chr(48 + math.floor(min(1, v) * 60)) for v in self.levels)
        self.bus.emit_signal(None, PATH, NAME, 'Levels', GLib.Variant('(s)', (text,)))


Gst.init(None)
loop = GLib.MainLoop()
for number in (signal.SIGTERM, signal.SIGINT):
    GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, number, loop.quit)
visualiser = Visualiser()
loop.run()
if visualiser.pipeline:
    visualiser.stop()
