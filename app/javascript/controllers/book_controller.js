import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    async handle(e) {
        e.preventDefault()

        const authenticityToken = document.querySelector('meta[name="csrf-token"]').content

        const data = {
            authenticity_token: authenticityToken,
            shipment: {
                applied_rate_uid: e.currentTarget.dataset.appliedRateUid,
                booked_at: new Date(),
                quote_only: false
            }
        }

        const response = await fetch(e.currentTarget.dataset.url, {
            credentials: 'include',
            method: 'PATCH',
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'X-CSRF-Token': authenticityToken
            },
            body: JSON.stringify(data)
        })
        const body = await response.json()

        if (!response.ok) {
            window.alert(Object.values(body).flat().join('\n'))
            window.Turbo.visit(window.location.href, { action: 'replace' })
            return
        }

        window.Turbo.visit(body.location)
    }
}
