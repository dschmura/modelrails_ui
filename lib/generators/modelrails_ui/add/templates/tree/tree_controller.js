import { Controller } from "@hotwired/stimulus"
import { TypeAhead } from "keyboard/keyboard_nav"

// The WAI-ARIA tree view: one Tab stop, and keys that follow the shape of the tree.
export default class extends Controller {
  static targets = ["item", "group"]
  #stop = null
  #typed = new TypeAhead()

  connect() {
    this.#closeNewGroups()
    this.#stop = this.itemTargets.find((item) => item.getAttribute("tabindex") === "0")
    this.#keepOneStop()
  }

  disconnect() {
    this.#typed.cancel()
  }

  // Tab comes back to the row that last had focus.
  remember({ target }) {
    if (!this.itemTargets.includes(target)) return

    this.#stop = target
    this.#keepOneStop()
  }

  // The arrow opens a link's items. The rest of the link still goes where it goes.
  press(event) {
    const item = event.target.closest("[data-tree-target~=item]")
    if (!item?.hasAttribute("aria-expanded")) return
    if (item.localName === "a" && !event.target.closest("[data-tree-target~=toggle]")) return

    event.preventDefault()
    this.#setOpen(item, !this.#isOpen(item))
  }

  move(event) {
    const { key, target: item } = event
    if (event.defaultPrevented || event.ctrlKey || event.altKey || event.metaKey) return
    if (!this.itemTargets.includes(item)) return

    const act = key === " " && this.#spaceFitsTyped ? null : this.#actions(item)[key]
    if (!act && key.length !== 1) return

    event.preventDefault()
    if (!act) return this.#goToTyped(key, item)

    this.#typed.cancel()
    act(event)
  }

  #actions(item) {
    const rows = this.#rows
    const place = rows.indexOf(item)
    const rightToLeft = getComputedStyle(this.element).direction === "rtl"
    const closed = item.getAttribute("aria-expanded") === "false"
    const goIn = () => closed ? this.#setOpen(item, true) : this.#groupOf(item)?.querySelector("[role=treeitem]")?.focus()
    const goOut = () => this.#isOpen(item) ? this.#setOpen(item, false) : this.#parentOf(item)?.focus()
    const press = ({ repeat }) => { if (!repeat) item.click() }

    return {
      ArrowDown: () => rows[place + 1]?.focus(),
      ArrowUp: () => rows[place - 1]?.focus(),
      ArrowRight: rightToLeft ? goOut : goIn,
      ArrowLeft: rightToLeft ? goIn : goOut,
      Home: () => rows[0].focus(),
      End: () => rows.at(-1).focus(),
      Enter: press,
      " ": press,
      "*": () => this.#openLevel(item)
    }
  }

  // "new" and a space can still be "New York". With no such row, Space presses the one they are on.
  get #spaceFitsTyped() {
    const start = `${this.#typed.buffer} `
    return start !== " " && this.#rows.some((row) => row.textContent.trim().toLowerCase().startsWith(start))
  }

  // From the second letter on, the row someone is already on may still be the one they mean.
  #goToTyped(letter, item) {
    const rows = this.#rows
    const from = rows.indexOf(item) - (this.#typed.push(letter).length > 1 ? 1 : 0)
    rows[this.#typed.match(rows, from)]?.focus()
  }

  // The server sends every list open, for a page without JavaScript, and marks the ones to close.
  #closeNewGroups() {
    this.groupTargets.filter((group) => group.dataset.start === "closed").forEach((group) => {
      delete group.dataset.start
      group.hidden = true
      group.previousElementSibling.setAttribute("aria-expanded", "false")
    })
  }

  #openLevel(item) {
    this.itemTargets
      .filter((other) => this.#parentOf(other) === this.#parentOf(item) && other.hasAttribute("aria-expanded"))
      .forEach((other) => this.#setOpen(other, true))
  }

  #setOpen(item, open) {
    const group = this.#groupOf(item)
    if (!open && group.contains(document.activeElement)) item.focus()
    if (!open && group.contains(this.#stop)) this.#stop = item
    item.setAttribute("aria-expanded", String(open))
    group.hidden = !open
    this.#keepOneStop()
  }

  #isOpen(item) {
    return item.getAttribute("aria-expanded") === "true"
  }

  // A row's own items are the list right after it.
  #groupOf(item) {
    return item.nextElementSibling
  }

  #parentOf(item) {
    return item.closest("[role=group]")?.previousElementSibling
  }

  // The rows someone can reach now: none of the lists around them is closed.
  get #rows() {
    return this.itemTargets.filter((item) => !item.closest("[role=group][hidden]"))
  }

  #keepOneStop() {
    const rows = this.#rows
    if (!rows.includes(this.#stop)) this.#stop = rows.find((row) => row.ariaCurrent) ?? rows[0]
    this.itemTargets.forEach((row) => row.setAttribute("tabindex", row === this.#stop ? "0" : "-1"))
  }
}
