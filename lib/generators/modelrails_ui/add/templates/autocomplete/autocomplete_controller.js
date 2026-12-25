import { Controller } from "@hotwired/stimulus"
import { nextActive } from "keyboard/keyboard_nav"
import * as topLayer from "overlays/top_layer"

const TEXT_KEYS = ["ArrowLeft", "ArrowRight", "Home", "End"]

export default class extends Controller {
  static targets = ["input", "list", "option", "status"]

  #picked = false

  // Turbo's page cache keeps a list that was open.
  connect() {
    this.close()
  }

  suggest() {
    this.#picked = false
    if (this.inputTarget.value.trim() && this.#canSuggest) this.#open()
    else this.close()
  }

  // After a pick the browser sends a `change` of its own when the field is left.
  skipRepeat(event) {
    if (event.isTrusted && this.#picked) event.stopImmediatePropagation()
  }

  navigate(event) {
    // These keys belong to an input method. In Safari only the code 229 says so, for the last Enter.
    if (event.defaultPrevented || event.isComposing || event.keyCode === 229) return
    if (event.shiftKey || event.ctrlKey || event.altKey || event.metaKey) return

    if (["ArrowDown", "ArrowUp"].includes(event.key)) this.#move(event)
    else if (event.key === "Enter") this.#pickActive(event)
    else if (event.key === "Escape") this.#dismiss(event)
    else if (TEXT_KEYS.includes(event.key)) this.#highlight(null)
  }

  // A press on the list would take focus from the field, and that closes the list before the click.
  keepFocus(event) {
    event.preventDefault()
  }

  pick({ target }) {
    const option = this.optionTargets.find((option) => option.contains(target))
    if (option) this.#pick(option)
  }

  close() {
    topLayer.hide(this.listTarget)
    topLayer.disable(this.listTarget)
    this.listTarget.hidden = true
    this.inputTarget.setAttribute("aria-expanded", "false")
    this.#highlight(null)
    this.#announce("")
  }

  #open() {
    const matches = this.#filter()
    if (matches.length === 0) {
      this.close()
      this.#announce(this.statusTarget.dataset.empty)
      return
    }

    this.listTarget.hidden = false
    topLayer.enable(this.listTarget)
    topLayer.show(this.listTarget)
    this.inputTarget.setAttribute("aria-expanded", "true")
    this.#highlight(null)
    this.#announce(this.#count(matches.length))
  }

  #filter() {
    const text = this.inputTarget.value.trim().toLowerCase()
    this.optionTargets.forEach((option) => { option.hidden = !option.textContent.toLowerCase().includes(text) })
    return this.#shown
  }

  #move(event) {
    if (!this.#canSuggest) return

    event.preventDefault()
    if (!this.#isOpen) this.#open()
    if (this.#isOpen) this.#highlight(nextActive(this.#shown, this.#shown.indexOf(this.#active), event.key))
  }

  // With nothing highlighted, Enter sends the form. A held key picks, and must not go on to send it.
  #pickActive(event) {
    if (event.repeat) return event.preventDefault()
    if (!this.#active) return this.close()

    event.preventDefault()
    this.#pick(this.#active)
  }

  // Only the first Escape is for the list. The next one is for the dialog around it.
  #dismiss(event) {
    if (!this.#isOpen) return

    event.preventDefault()
    this.close()
  }

  // Closed last, because the field suggests again when it hears its own `input`.
  #pick(option) {
    if (this.inputTarget.value !== option.textContent) {
      this.inputTarget.value = option.textContent
      this.inputTarget.dispatchEvent(new Event("input", { bubbles: true }))
      this.#picked = true
      this.inputTarget.dispatchEvent(new Event("change", { bubbles: true }))
    }
    this.close()
  }

  #highlight(option) {
    this.optionTargets.forEach((other) => other.setAttribute("aria-selected", String(other === option)))
    if (!option) return this.inputTarget.removeAttribute("aria-activedescendant")

    this.inputTarget.setAttribute("aria-activedescendant", option.id)
    option.scrollIntoView({ block: "nearest" })
  }

  #count(number) {
    const { one, other } = this.statusTarget.dataset
    return number === 1 ? one : other.replace("%{count}", number)
  }

  // Written only when it changes, or the same count is read out at every key.
  #announce(text) {
    if (this.statusTarget.textContent !== text) this.statusTarget.textContent = text
  }

  // A script can fill in the field while the person is somewhere else.
  get #canSuggest() {
    return document.activeElement === this.inputTarget && !this.inputTarget.readOnly
  }

  get #isOpen() {
    return !this.listTarget.hidden
  }

  get #shown() {
    return this.optionTargets.filter((option) => !option.hidden)
  }

  get #active() {
    return this.#shown.find((option) => option.id === this.inputTarget.getAttribute("aria-activedescendant"))
  }
}
