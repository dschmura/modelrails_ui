import { Controller } from "@hotwired/stimulus"

// The WAI-ARIA tree view: one Tab stop, and keys that follow the shape of the tree.
export default class extends Controller {
  static targets = ["item"]
  #stop = null

  connect() {
    this.#stop = this.itemTargets.find((item) => item.getAttribute("tabindex") === "0")
    this.#keepOneStop()
  }

  // Tab comes back to the row that last had focus.
  remember({ target }) {
    if (!this.itemTargets.includes(target)) return

    this.#stop = target
    this.#keepOneStop()
  }

  move(event) {
    const { key, target: item } = event
    if (event.defaultPrevented || event.ctrlKey || event.altKey || event.metaKey) return
    if (!this.itemTargets.includes(item)) return

    const act = this.#actions(item)[key]
    if (!act) return

    event.preventDefault()
    act(event)
  }

  #actions(item) {
    const rows = this.itemTargets
    const place = rows.indexOf(item)
    const rightToLeft = getComputedStyle(this.element).direction === "rtl"
    const goIn = () => this.#groupOf(item)?.querySelector("[role=treeitem]")?.focus()
    const goOut = () => this.#parentOf(item)?.focus()
    const press = ({ repeat }) => { if (!repeat) item.click() }

    return {
      ArrowDown: () => rows[place + 1]?.focus(),
      ArrowUp: () => rows[place - 1]?.focus(),
      ArrowRight: rightToLeft ? goOut : goIn,
      ArrowLeft: rightToLeft ? goIn : goOut,
      Home: () => rows[0].focus(),
      End: () => rows.at(-1).focus(),
      Enter: press,
      " ": press
    }
  }

  // A row's own items are the list right after it.
  #groupOf(item) {
    return item.nextElementSibling
  }

  #parentOf(item) {
    return item.closest("[role=group]")?.previousElementSibling
  }

  #keepOneStop() {
    const rows = this.itemTargets
    if (!rows.includes(this.#stop)) this.#stop = rows.find((row) => row.ariaCurrent) ?? rows[0]
    rows.forEach((row) => row.setAttribute("tabindex", row === this.#stop ? "0" : "-1"))
  }
}
