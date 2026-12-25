import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "toggle"]
  static values = { show: String, hide: String, showLabel: String, hideLabel: String }

  connect() {
    document.addEventListener("submit", this.#maskBeforeSending, true)
    this.toggleTarget.hidden = false
    this.#draw()
  }

  disconnect() {
    document.removeEventListener("submit", this.#maskBeforeSending, true)
  }

  toggle() {
    this.#setType(this.#isShown ? "password" : "text")
  }

  // Someone who is typing goes on typing.
  keepFocus(event) {
    if (document.activeElement === this.inputTarget) event.preventDefault()
  }

  // The browser may keep what was in a text field, and offer it next time.
  #maskBeforeSending = ({ target }) => {
    if (target === this.inputTarget.form) this.#setType("password")
  }

  get #isShown() {
    return this.inputTarget.type === "text"
  }

  // Changing the type of a field in use sends its cursor to the start once the page is laid out,
  // so that is done first, by asking for a size.
  #setType(type) {
    const { selectionStart, selectionEnd, selectionDirection } = this.inputTarget
    this.inputTarget.type = type
    if (document.activeElement === this.inputTarget) {
      this.inputTarget.getBoundingClientRect()
      this.inputTarget.setSelectionRange(selectionStart, selectionEnd, selectionDirection)
    }
    this.#draw()
  }

  // The button says what it will do, so it needs no pressed state.
  #draw() {
    this.toggleTarget.textContent = this.#isShown ? this.hideValue : this.showValue
    this.toggleTarget.setAttribute("aria-label", this.#isShown ? this.hideLabelValue : this.showLabelValue)
  }
}
