import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { template: String, region: String }

  show() {
    const template = document.getElementById(this.templateValue)
    const region = document.getElementById(this.regionValue)
    if (!template?.content || !region) return

    const copy = template.content.cloneNode(true)
    Array.from(copy.children).forEach(toast => toast.addEventListener("turbo:before-morph-element", this.#stay))
    region.append(copy)
  }

  // The server never sent this toast, so a page refresh would take it away.
  #stay = (event) => {
    if (event.target === event.currentTarget && !event.detail.newElement) event.preventDefault()
  }
}
