import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static values = { dateStyle: { type: String, default: 'numeric' }, locale: String, timeStyle: { type: String, default: 'short' }, timeZone: String }

    connect() {
        this.updateTime()
    }

    timeZoneValueChanged() {
        this.updateTime()
    }

    updateTime() {
        const isoDate = this.element.getAttribute('datetime')
        const date = new Date(isoDate)

        if (isNaN(date.getTime())) {
            console.warn(`Invalid ISO-8601 date: ${isoDate}`)
            return
        }

        const locale = this.localeValue || undefined
        const timeZone = this.timeZoneValue || undefined
        const timeStyle = this.timeStyleValue || undefined

        try {
            const dateOptions = this.dateStyleValue === 'numeric' ? { day: 'numeric', month: 'numeric', year: 'numeric' } : { dateStyle: this.dateStyleValue }
            const localDate = new Intl.DateTimeFormat(locale, { ...dateOptions, timeZone }).format(date)

            if (!timeStyle) {
                this.element.textContent = localDate
                return
            }

            const localTime = new Intl.DateTimeFormat(locale, { timeStyle, timeZone }).format(date)
            const timeZoneName = new Intl.DateTimeFormat(locale, { timeZoneName: 'short', timeZone })
                .formatToParts(date)
                .find((part) => part.type === 'timeZoneName')
                .value

            this.element.textContent = `${localDate} ${localTime} ${timeZoneName}`
        } catch (error) {
            console.warn(`Invalid time zone: ${timeZone}`, error)
        }
    }
}
