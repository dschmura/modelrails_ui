import { Controller } from "@hotwired/stimulus"

// How long an answer may take to finish arriving before we say it couldn't load.
const PATIENCE = 10000

// Says that a Turbo Frame is loading, the first time it does, and what to know when it can't.
export default class extends Controller {
  static targets = ["frame", "status", "message"]
  static values = { loading: String, failed: String }

  #loaded = false

  // Turbo may have started, finished or given up before this controller was here to see it.
  connect() {
    const frame = this.frameTarget
    const gaveUp = frame.querySelector(":scope > .turbo-frame-error")
    this.#loaded = frame.hasAttribute("complete") && !gaveUp
    if (gaveUp) {
      gaveUp.remove()
      this.#fail()
    } else if (!this.#loaded) {
      this.#catchUp()
    }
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

  started({ target }) {
    if (target !== this.frameTarget) return

    this.#say(this.messageTarget, "")
    if (!this.#loaded) this.#say(this.statusTarget, this.loadingValue)
  }

  loaded({ target }) {
    if (target !== this.frameTarget) return

    this.#loaded = true
    this.frameTarget.hidden = false
    this.#say(this.statusTarget, "")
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

    const html = await fetchResponse.responseHTML.catch(({ name }) => name === "AbortError")
    if (!html) this.#fail()
  }

  unreachable({ target }) {
    if (target === this.frameTarget) this.#fail()
  }

  // What loaded before stays. A placeholder goes, or it would promise something still on its way.
  #fail() {
    this.frameTarget.hidden = !this.#loaded
    this.#say(this.statusTarget, "")
    this.#say(this.messageTarget, this.failedValue)
  }

  // Writing the same words again would say them again.
  #say(region, text) {
    if (region.textContent !== text) region.textContent = text
  }
}
