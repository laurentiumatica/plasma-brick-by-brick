import org.kde.ksysguard.sensors as Sensors
Source {
    Sensors.Sensor { id: sn; sensorId: "memory/physical/usedPercent"; updateRateLimit: 2000 }
    available: sn.value !== undefined
    percent: Number(sn.value ?? 0)
    warning: percent >= 90
    title: "Memory"
    hint: "Turns red at 90%"
    label: "RAM"
    icon: "memory-symbolic"
}
