import { Controller } from "@hotwired/stimulus"

// How long an answer may take to finish arriving before we say it couldn't load.
const PATIENCE = 10000

// Says that a Turbo Frame is loading, the first time it does, and what to know when it can't.
export default class extends Controller {
  static targets = ["frame", "status", "message", "retry"]
  static values = { src: String, loading: String, failed: String }

  #loaded = false
  #address = null
  #arriving = false
  #served = null

  // Turbo may have started, finished or given up before this controller was here to see it.
  connect() {
    this.element.addEventListener("turbo:before-morph-element", this.#keepWhatIsThere)
    this.#served = this.srcValue
    const frame = this.frameTarget
    const gaveUp = frame.querySelector(":scope > .turbo-frame-error")
    this.#loaded = (frame.hasAttribute("complete") || frame.getAttribute("refresh") === "morph") && !gaveUp
    if (gaveUp) {
      gaveUp.remove()
      this.#fail()
    } else if (this.#loaded) {
      this.loaded({ target: frame })
    } else {
      // The page may be back from Turbo's cache, where a part that had failed loads by itself.
      frame.hidden = false
      this.retryTarget.hidden = true
      this.#say(this.messageTarget, "")
      this.#say(this.statusTarget, "")
      this.#catchUp()
    }
  }

  disconnect() {
    this.element.removeEventListener("turbo:before-morph-element", this.#keepWhatIsThere)
  }

  // "busy" goes as soon as an answer begins to arrive. `loaded` stays open until it is shown, or for
  // good if it was cut off. Asking again before that would stop an answer that is on its way.
  async #catchUp() {
    const frame = this.frameTarget
    const { loaded } = frame
    if (frame.hasAttribute("busy")) return this.#say(this.statusTarget, this.loadingValue)
    if (!await Promise.race([loaded, true])) return this.#askAgain()

    this.#say(this.statusTarget, this.loadingValue)
    await Promise.race([loaded, new Promise((resolve) => setTimeout(resolve, PATIENCE))])
    if (!this.#loaded && frame.loaded === loaded && !frame.hasAttribute("busy")) this.#fail()
  }

  // A redirect rewrites the frame's src, so the address first asked for is kept to try again.
  started({ target, detail: { url } }) {
    if (target !== this.frameTarget) return

    this.#address = url.href
    this.#arriving = false
    if (!this.#askedByThePage) this.#say(this.messageTarget, "")
    if (!this.#loaded) this.#say(this.statusTarget, this.loadingValue)
  }

  loaded({ target }) {
    if (target !== this.frameTarget) return

    this.#loaded = true
    // A page refresh reloads a "morph" frame instead of emptying it. An eager one still follows
    // its links when Turbo brings it back from its cache.
    this.frameTarget.setAttribute("refresh", "morph")
    this.frameTarget.loading = "eager"
    this.frameTarget.hidden = false
    this.#say(this.statusTarget, "")
    this.#say(this.messageTarget, "")
    if (this.retryTarget === document.activeElement) this.#focusFrame()
    this.retryTarget.hidden = true
  }

  // The button stays where it is until there is something to show, so focus is never lost.
  retry() {
    if (this.frameTarget.hasAttribute("busy") || this.#arriving) return

    this.#say(this.messageTarget, "")
    this.frameTarget.hidden = false
    this.frameTarget.src = this.#address ?? this.srcValue
  }

  // An answer Turbo ignored leaves no trace. A lazy frame that hasn't been asked for still waits.
  #askAgain() {
    const frame = this.frameTarget
    if (frame.loading === "eager") {
      frame.src = frame.src
    } else {
      // Starts Turbo's watch for it scrolling into view over again.
      this.#withoutAsking(() => {
        frame.loading = "eager"
        frame.loading = "lazy"
      })
    }
  }

  // Turbo asks as soon as `loading` says eager, unless the frame is "complete".
  #withoutAsking(change) {
    this.frameTarget.setAttribute("complete", "")
    change()
    this.frameTarget.removeAttribute("complete")
  }

  // An answer without our frame, such as a sign-in page. Turbo would write "Content missing".
  missing(event) {
    if (event.target !== this.frameTarget) return

    event.preventDefault()
    this.#fail()
  }

  // Turbo does nothing with an answer that is empty, cut off halfway or not a page. One it
  // stopped itself, to ask again, is not a failure.
  async answered({ target, detail: { fetchResponse } }) {
    if (target !== this.frameTarget) return

    // `loaded` settles for every answer that was read to the end, also one that never loads the part.
    this.#arriving = true
    this.frameTarget.loaded.then(() => this.#arriving = false)
    const html = await fetchResponse.responseHTML.catch(({ name }) => name === "AbortError")
    if (!html) this.#fail()
  }

  unreachable({ target }) {
    if (target === this.frameTarget) this.#fail()
  }

  // What loaded before stays. A placeholder goes, or it would promise something still on its way.
  #fail() {
    this.#arriving = false
    // Turbo ignores a new address on a lazy frame whose first answer never fully came.
    this.#withoutAsking(() => this.frameTarget.loading = "eager")
    this.frameTarget.hidden = !this.#loaded
    this.#say(this.statusTarget, "")
    this.#say(this.messageTarget, this.failedValue)
    this.retryTarget.hidden = false
  }

  // A page refresh asks for what is already there, so a message that is showing isn't said again.
  get #askedByThePage() {
    return this.#loaded && this.#address === new URL(this.#served, document.baseURI).href
  }

  #focusFrame() {
    this.frameTarget.tabIndex = -1
    this.frameTarget.focus()
  }

  // The server always sends the start: a placeholder, no message and no button. A frame gets here
  // when Turbo won't reload it: it hasn't loaded, someone followed a link, or its address is new.
  #keepWhatIsThere = (event) => {
    const { target, detail: { newElement } } = event
    if ([this.statusTarget, this.messageTarget, this.retryTarget].includes(target)) event.preventDefault()
    if (target !== this.frameTarget) return

    event.preventDefault()
    const src = newElement.getAttribute("src")
    if (src === this.#served) return

    target.hidden = false
    target.src = this.#served = src
  }

  // Writing the same words again would say them again.
  #say(region, text) {
    if (region.textContent !== text) region.textContent = text
  }
}
