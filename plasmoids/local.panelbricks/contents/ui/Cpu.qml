import org.kde.ksysguard.sensors as Sensors
Source {
    Sensors.Sensor { id: sn; sensorId: "cpu/all/usage"; updateRateLimit: 2000 }
    available: sn.value !== undefined
    percent: Number(sn.value ?? 0)
    warning: percent >= 90
    title: "CPU"
    hint: "Turns red at 90%"
    label: "CPU"
    icon: "cpu-symbolic"
}
