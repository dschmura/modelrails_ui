// Stands in for a host app's guard: an attribute the browser changed since the server
// sent it survives a morph. The components must work with it and without it.
const serverValues = new WeakMap()
const FORM_STATE = ["value", "checked", "selected"]
let incoming = null

const observer = new MutationObserver((records) => {
  for (const { target, attributeName: name, oldValue } of records) {
    if (FORM_STATE.includes(name)) continue
    const values = serverValues.get(target) ?? new Map()
    serverValues.set(target, values)
    if (!values.has(name)) values.set(name, oldValue)
    if (values.get(name) === target.getAttribute(name)) values.delete(name)
  }
})
observer.observe(document, { attributes: true, attributeOldValue: true, subtree: true })

document.addEventListener("turbo:before-morph-element", ({ detail }) => { incoming = detail.newElement })
document.addEventListener("turbo:before-morph-attribute", (event) => {
  const values = serverValues.get(event.target)
  const name = event.detail.attributeName
  if (!values?.has(name)) return

  event.preventDefault()
  values.set(name, incoming.getAttribute(name))
})
document.addEventListener("turbo:morph-element", () => observer.takeRecords())
