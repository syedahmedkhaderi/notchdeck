// Generate with NODE_PATH pointing to node_modules containing adhan@4.4.6.
process.env.TZ = 'Asia/Kolkata'
const { Coordinates, PrayerTimes, CalculationMethod, Madhab } = require('adhan')
const point = new Coordinates(13.0827, 80.2707)
const standard = CalculationMethod.Karachi()
const hanafi = CalculationMethod.Karachi()
hanafi.madhab = Madhab.Hanafi
const minutes = t => 60 * t.getHours() + t.getMinutes()
for (let d = new Date(2025, 0, 1); d.getFullYear() <= 2036; d.setDate(d.getDate() + 1)) {
    const p = new PrayerTimes(point, d, standard)
    const late = new PrayerTimes(point, d, hanafi)
    const key = d.getFullYear()*10000 + (d.getMonth()+1)*100 + d.getDate()
    console.log([key, ...[p.fajr, p.sunrise, p.dhuhr, p.asr, p.maghrib, p.isha, late.asr].map(minutes)].join(','))
}
