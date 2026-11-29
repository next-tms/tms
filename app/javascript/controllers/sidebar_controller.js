import { Controller } from "@hotwired/stimulus"
import { Offcanvas } from "bootstrap"

export default class extends Controller {
    reset() {
        Offcanvas.getInstance(this.element)?.dispose()
        this.element.classList.remove("hiding", "show", "showing")
        document.querySelectorAll(".offcanvas-backdrop").forEach((backdrop) => backdrop.remove())
    }
}
