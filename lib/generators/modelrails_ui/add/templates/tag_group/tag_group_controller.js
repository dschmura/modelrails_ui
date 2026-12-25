import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["list", "item", "remove", "empty", "status"]

  connect() {
    this.removeTargets.forEach((button) => { button.hidden = false })
  }

  remove({ currentTarget: button }) {
    const item = this.itemTargets.find((tag) => tag.contains(button))
    const place = this.itemTargets.indexOf(item)
    const { value, label, removedText } = item.dataset
    item.remove()
    this.#showWhatIsLeft()
    this.#focusNear(place)
    this.statusTarget.textContent = removedText

    this.element.dispatchEvent(new Event("change", { bubbles: true }))
    this.dispatch("removed", { detail: { value, label } })
  }

  // Focus is on the next button by now, and a held Enter would press that one too.
  ignoreHeldKey(event) {
    if (event.repeat) event.preventDefault()
  }

  // The next tag has moved into the empty place.
  #focusNear(place) {
    const next = this.removeTargets[place] ?? this.removeTargets[place - 1] ?? this.element
    next.focus()
  }

  #showWhatIsLeft() {
    this.listTarget.hidden = !this.hasItemTarget
    this.emptyTarget.hidden = this.hasItemTarget
  }
}
