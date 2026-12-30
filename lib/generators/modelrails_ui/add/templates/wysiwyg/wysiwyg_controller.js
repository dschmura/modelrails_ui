import { Controller } from "@hotwired/stimulus"

// What Trix leaves out of a toolbar: buttons that work from the keyboard and say whether they are on.
export default class extends Controller {
  static targets = ["button"]

  showPressed({ attributes }) {
    this.buttonTargets.forEach((button) => {
      button.setAttribute("aria-pressed", Boolean(attributes[button.dataset.trixAttribute]))
    })
  }

  // Trix listens for the mouse button going down. A press from the keyboard is a click with no count.
  press(event) {
    if (event.detail > 0) return

    event.currentTarget.dispatchEvent(new MouseEvent("mousedown", { bubbles: true, cancelable: true }))
  }
}
