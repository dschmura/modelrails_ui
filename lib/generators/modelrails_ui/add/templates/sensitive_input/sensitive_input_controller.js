import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "toggle"]
  static values = { show: String, hide: String, showLabel: String, hideLabel: String }

  #sent = null
  #saved = null
  #isUnsaved = false

  connect() {
    document.addEventListener("submit", this.#maskBeforeSending, true)
    document.addEventListener("turbo:submit-start", this.#noteSending)
    document.addEventListener("turbo:submit-end", this.#noteSaved)
    this.element.addEventListener("turbo:before-morph-element", this.#prepareForMorph)
    this.element.addEventListener("turbo:before-morph-attribute", this.#keepAsLeft)
    this.element.addEventListener("turbo:morph-element", this.#drawAfterMorph)
    this.toggleTarget.hidden = false
    this.#draw()
  }

  disconnect() {
    document.removeEventListener("submit", this.#maskBeforeSending, true)
    document.removeEventListener("turbo:submit-start", this.#noteSending)
    document.removeEventListener("turbo:submit-end", this.#noteSaved)
    this.element.removeEventListener("turbo:before-morph-element", this.#prepareForMorph)
    this.element.removeEventListener("turbo:before-morph-attribute", this.#keepAsLeft)
    this.element.removeEventListener("turbo:morph-element", this.#drawAfterMorph)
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

  // Decided once, because the value attribute is what the server last wrote until the morph changes it.
  #prepareForMorph = ({ target }) => {
    if (target !== this.inputTarget) return

    this.#isUnsaved = target.value !== (this.#saved ?? target.defaultValue)
    if (!this.#isUnsaved) this.#saved = null
  }

  // A refresh brings what the server knows: a masked field, no button, and not what was typed.
  #keepAsLeft = (event) => {
    const { target, detail: { attributeName } } = event
    const isTyped = attributeName === "value" && this.#isUnsaved
    if (target === this.inputTarget && (isTyped || attributeName === "type")) event.preventDefault()
    if (target === this.toggleTarget && attributeName === "hidden") event.preventDefault()
  }

  #drawAfterMorph = ({ target }) => {
    if (target === this.element) this.#draw()
  }

  // What the form has sent is the server's to keep, change or clear. What is typed meanwhile is not.
  #noteSending = ({ target }) => {
    if (target === this.inputTarget.form) this.#sent = this.inputTarget.value
  }

  #noteSaved = ({ target, detail: { success } }) => {
    if (success && target === this.inputTarget.form) this.#saved = this.#sent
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
