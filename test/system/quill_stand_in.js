// Stands in for Quill 2, which comes from a CDN: the parts the wysiwyg controller uses.
export default class Quill {
  history = { clear() {} }
  clipboard = { convert: ({ html }) => this.#inQuillsMarkup(html) }

  constructor(container) {
    this.root = document.createElement("div")
    this.root.contentEditable = "true"
    this.root.ariaLabel = "editor"
    container.append(this.root)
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

  #inQuillsMarkup(html) {
    return html.replace(/<ul>(.*?)<\/ul>/g, (_list, items) => `<ol>${items.replaceAll("<li>", '<li data-list="bullet">')}</ol>`)
  }
}
