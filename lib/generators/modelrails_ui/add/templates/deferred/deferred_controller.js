import { Controller } from "@hotwired/stimulus"

// Says that a Turbo Frame is loading, the first time it does.
export default class extends Controller {
  static targets = ["frame", "status"]
  static values = { loading: String }

  #loaded = false

  // Turbo may have started, or finished, before this controller was here to see it.
  async connect() {
    const frame = this.frameTarget
    this.#loaded = frame.hasAttribute("complete")
    // "busy" goes as soon as an answer begins to arrive. `loaded` stays open until it is shown.
    const loading = frame.hasAttribute("busy") || await Promise.race([frame.loaded, true])
    this.#say(loading && !this.#loaded ? this.loadingValue : "")
  }

  started({ target }) {
    if (target === this.frameTarget && !this.#loaded) this.#say(this.loadingValue)
  }

  loaded({ target }) {
    if (target !== this.frameTarget) return

    this.#loaded = true
    this.#say("")
  }

  // Writing the same words again would say them again.
  #say(text) {
    if (this.statusTarget.textContent !== text) this.statusTarget.textContent = text
  }
}
