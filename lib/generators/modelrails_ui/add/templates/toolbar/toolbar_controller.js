import { Controller } from "@hotwired/stimulus"

const CONTROLS = "button, a[href], input:not([type=hidden]), select, textarea, summary"

// One Tab stop for the whole toolbar; the arrow keys, Home and End move between its controls.
export default class extends Controller {
  #stop = null

  connect() {
    this.#stop = this.#controls.find((control) => control.getAttribute("tabindex") === "0")
    this.#keepOneStop()
  }

  // Tab comes back to the control that last had focus.
  remember({ target }) {
    if (!this.#controls.includes(target)) return

    this.#stop = target
    this.#keepOneStop()
  }

  move(event) {
    if (event.defaultPrevented || event.shiftKey || event.ctrlKey || event.altKey || event.metaKey) return
    if (event.isComposing || this.#cursorCanMove(event)) return

    const controls = this.#controls
    const from = controls.indexOf(event.target)
    const to = this.#destination(event.key, from, controls.length)
    if (from < 0 || to === null) return

    event.preventDefault()
    controls[to].focus()
  }

  // A menu button opens its menu with Down and Up too, which would leave no way past it in a
  // column. Enter and Space still open it.
  passMenuButton(event) {
    if (this.element.getAttribute("aria-orientation") !== "vertical" || !this.#arrowsIn(this.element).includes(event.key)) return
    if (!event.target.matches("[aria-haspopup]:not(input, [aria-expanded=true])")) return

    this.move(event)
    if (event.defaultPrevented) event.stopPropagation()
  }

  // A box that hides its cursor, such as a number, reports null. Staying would strand people in it.
  #cursorCanMove({ target, key }) {
    const { selectionStart: start, selectionEnd: end, value, readOnly } = target
    if ((start ?? null) === null || readOnly) return false
    if (start !== end || key === "Home" || key === "End") return true

    const [back, forward] = this.#arrowsIn(target)
    return (key === back && start > 0) || (key === forward && end < value.length)
  }

  #destination(key, from, count) {
    const [back, forward] = this.#arrowsIn(this.element)
    switch (key) {
      case forward: return (from + 1) % count
      case back: return (from - 1 + count) % count
      case "Home": return 0
      case "End": return count - 1
      default: return null
    }
  }

  // A box can read the other way from its toolbar.
  #arrowsIn(element) {
    if (this.element.getAttribute("aria-orientation") === "vertical") return ["ArrowUp", "ArrowDown"]

    const rightToLeft = getComputedStyle(element).direction === "rtl"
    return rightToLeft ? ["ArrowRight", "ArrowLeft"] : ["ArrowLeft", "ArrowRight"]
  }

  #keepOneStop() {
    const controls = this.#controls
    if (!controls.includes(this.#stop)) this.#stop = controls[0]
    controls.forEach((control) => control.setAttribute("tabindex", control === this.#stop ? "0" : "-1"))
  }

  get #controls() {
    return [...this.element.querySelectorAll(CONTROLS)]
  }
}
