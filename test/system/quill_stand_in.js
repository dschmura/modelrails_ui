// Stands in for Quill 2, which comes from a CDN: the parts the wysiwyg controller uses.
export default class Quill {
  history = { clear() {} }
  clipboard = { convert: ({ html }) => this.#inQuillsMarkup(html) }

  keyboard = {
    bindings: {
      Tab: [
        { shiftKey: false, handler: () => this.format("indent", "+1") },
        { shiftKey: true, handler: () => this.format("indent", "-1") }
      ],
      b: [{ shiftKey: false, ctrlKey: true, handler: () => this.format("bold", true) }]
    }
  }

  constructor(container, { modules: { toolbar } }) {
    this.root = document.createElement("div")
    this.root.contentEditable = "true"
    this.root.ariaLabel = "editor"
    container.append(this.root)
    if (toolbar) container.before(this.#toolbar(Array.isArray(toolbar) ? toolbar : [["bold"], [{ list: "bullet" }]]))
    this.root.addEventListener("keydown", (event) => this.#runBinding(event))
    // Quill drops a list that isn't in its own markup.
    new MutationObserver(() => this.root.querySelectorAll("ul").forEach((list) => list.remove()))
      .observe(this.root, { childList: true })
  }

  on(_name, changed) {
    this.root.addEventListener("input", changed)
  }

  setContents(html) {
    this.root.innerHTML = html
  }

  format(name, value) {
    this.root.dataset[name] = value
  }

  #runBinding(event) {
    const binding = this.keyboard.bindings[event.key]?.find(({ shiftKey, ctrlKey = false }) =>
      shiftKey === event.shiftKey && ctrlKey === event.ctrlKey)
    if (!binding) return

    binding.handler()
    event.preventDefault()
  }

  #toolbar(groups) {
    const toolbar = document.createElement("div")
    for (const control of groups.flat()) {
      const [name, value] = typeof control === "string" ? [control, true] : Object.entries(control)[0]
      const button = document.createElement("button")
      button.type = "button"
      button.ariaLabel = value === true ? name : `${name}: ${value}`
      button.addEventListener("click", () => this.format(name, value))
      toolbar.append(button)
    }
    return toolbar
  }

  #inQuillsMarkup(html) {
    return html.replace(/<ul>(.*?)<\/ul>/g, (_list, items) => `<ol>${items.replaceAll("<li>", '<li data-list="bullet">')}</ol>`)
  }
}
