import { Controller } from "@hotwired/stimulus"

// Shows WHICH files a file input has selected — the native control only shows a count
// ("3 files"). On change: one pill per file into the list (cloned from the <template>),
// and the selection mirrored into the always-present sr-only status live region.
// INVARIANT: file names are written via textContent, never innerHTML — names are
// user-controlled. The one/many/none values are host-supplied strings with
// %{count}/%{names} placeholders.
export default class extends Controller {
  static targets = ["input", "list", "pill", "status"]
  static values = { one: String, many: String, none: String, remove: String, removed: String }

  connect() {
    this.element.addEventListener("turbo:before-morph-element", this.#keepNames)
    this.element.addEventListener("turbo:morph-element", this.#dropLostNames)
  }

  disconnect() {
    this.element.removeEventListener("turbo:before-morph-element", this.#keepNames)
    this.element.removeEventListener("turbo:morph-element", this.#dropLostNames)
  }

  update() {
    this.#showFiles()
    this.statusTarget.textContent = this.#announcement(this.#files)
  }

  remove({ currentTarget: button }) {
    const place = this.#removeButtons.indexOf(button)
    const { name } = this.#files[place]
    this.#replaceFiles(this.#files.toSpliced(place, 1))
    const next = this.#removeButtons[place] ?? this.#removeButtons[place - 1] ?? this.inputTarget
    next.focus()
    this.statusTarget.textContent = `${this.removedValue.replaceAll("%{name}", () => name)} ${this.#announcement(this.#files)}`
  }

  // Focus is on the next button by now, and a held Enter would press that one too.
  ignoreHeldKey(event) {
    if (event.repeat) event.preventDefault()
  }

  get #files() {
    return Array.from(this.inputTarget.files)
  }

  get #removeButtons() {
    return Array.from(this.listTarget.querySelectorAll("button"))
  }

  // The page hears of it as it does when a person chooses files.
  #replaceFiles(files) {
    const transfer = new DataTransfer()
    files.forEach((file) => transfer.items.add(file))
    this.inputTarget.files = transfer.files
    for (const type of ["input", "change"]) this.inputTarget.dispatchEvent(new Event(type, { bubbles: true }))
  }

  #showFiles() {
    this.listTarget.replaceChildren(...this.#files.map((file) => this.#item(file)))
    this.listTarget.hidden = this.#files.length === 0
  }

  // Left alone rather than written again, which would announce the names again.
  #keepNames = (event) => {
    if (event.target === this.element) this.#countBeforeMorph = this.inputTarget.files.length
    const showsNames = event.target === this.listTarget || event.target === this.statusTarget
    if (showsNames && this.inputTarget.files.length > 0) event.preventDefault()
  }

  // An input whose id changed is a new input, without the files.
  #dropLostNames = ({ target }) => {
    if (target === this.element && this.inputTarget.files.length !== this.#countBeforeMorph) this.update()
  }

  #countBeforeMorph = 0

  #item(file) {
    const item = this.pillTarget.content.firstElementChild.cloneNode(true)
    const name = item.querySelector("[data-name]") ?? item
    name.textContent = file.name
    item.querySelector("button")?.setAttribute("aria-label", this.removeValue.replaceAll("%{name}", () => file.name))
    const picture = item.querySelector("img")
    if (picture && file.type.startsWith("image/")) this.#show(file, picture)
    return item
  }

  // Hidden until it has loaded, because a browser can't read every kind of picture.
  #show(file, picture) {
    const url = URL.createObjectURL(file)
    picture.onload = () => {
      picture.hidden = false
      URL.revokeObjectURL(url)
    }
    picture.onerror = () => URL.revokeObjectURL(url)
    picture.src = url
  }

  #announcement(files) {
    if (files.length === 0) return this.noneValue
    const template = files.length === 1 ? this.oneValue : this.manyValue
    return template
      .replaceAll("%{count}", String(files.length))
      .replaceAll("%{names}", files.map((file) => file.name).join(", "))
  }
}
