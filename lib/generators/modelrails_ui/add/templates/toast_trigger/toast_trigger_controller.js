import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { template: String, region: String }

  show() {
    const template = document.getElementById(this.templateValue)
    const region = document.getElementById(this.regionValue)
    if (template?.content && region) region.append(template.content.cloneNode(true))
  }
}
