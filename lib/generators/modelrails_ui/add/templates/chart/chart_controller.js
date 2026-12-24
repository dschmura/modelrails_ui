// Chart.js is an OPT-IN dependency — pin it only when you use the chart component:
//   pin "chart.js", to: "https://cdn.jsdelivr.net/npm/chart.js@4/+esm"
// It is imported lazily (inside connect), so this controller is inert until a chart
// is on the page: an app that adopts the component but never renders one pays nothing,
// and an app that hasn't pinned Chart.js gets a one-line hint, not a per-page error.
// The accessible data table renders server-side regardless.
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    type: { type: String, default: "bar" },
    config: { type: String, default: "{}" }
  }

  #chart = null
  #drawnConfig = null

  async connect() {
    let Chart, registerables
    try {
      ({ Chart, registerables } = await import("chart.js"))
    } catch {
      console.info(
        '[ui:chart] Chart.js is not pinned — the chart will not draw. Add to config/importmap.rb:\n' +
        '  pin "chart.js", to: "https://cdn.jsdelivr.net/npm/chart.js@4/+esm"\n' +
        "The accessible data table renders without it."
      )
      return
    }
    Chart.register(...registerables)

    this.#drawnConfig = this.configValue
    const { labels, datasets, options } = this.#config
    this.#chart = new Chart(this.element, {
      type: this.typeValue,
      data: { labels, datasets },
      options: { responsive: true, maintainAspectRatio: true, ...options, ...this.#stillness(options) }
    })
    this.element.addEventListener("turbo:morph-element", this.#redraw)
  }

  disconnect() {
    this.element.removeEventListener("turbo:morph-element", this.#redraw)
    this.#chart?.destroy()
    this.#chart = null
  }

  // Chart.js animates whatever the visitor's setting says, and a series can have its own.
  get #isStill() { return window.matchMedia("(prefers-reduced-motion: reduce)").matches }

  get #config() {
    const config = JSON.parse(this.configValue)
    if (this.#isStill) config.datasets.forEach((dataset) => { delete dataset.animation; delete dataset.animations })
    return config
  }

  // `false` turns the tooltip, or every plugin, off. It stays `false`.
  #stillness(options) {
    if (!this.#isStill) return {}

    const plugins = options?.plugins ?? {}
    const tooltip = plugins.tooltip ?? {}
    return {
      animation: { ...options?.animation, duration: 0 },
      animations: {},
      plugins: plugins && { ...plugins, tooltip: tooltip && { ...tooltip, animation: false } }
    }
  }

  // A refresh takes away the size Chart.js gave the canvas, which empties it.
  #redraw = () => {
    this.#chart.resize()
    if (this.configValue !== this.#drawnConfig) this.#drawNewData()
  }

  // Chart.js knows a series by its object. Each keeps its own, so what is hidden stays hidden
  // and the drawing moves from the old numbers. By name, because places change.
  #drawNewData() {
    const chart = this.#chart
    const series = [...chart.data.datasets]
    const slices = chart.data.labels.map((label, i) => ({ label, shows: chart.getDataVisibility(i) }))

    this.#drawnConfig = this.configValue
    const { labels, datasets } = this.#config
    chart.data.labels = labels
    chart.data.datasets = datasets.map((dataset) => {
      const drawn = this.#takeNamed(dataset.label, series)
      if (!drawn) return dataset

      Object.keys(drawn).forEach((key) => delete drawn[key])
      return Object.assign(drawn, dataset)
    })
    labels.forEach((label, i) => {
      const shows = this.#takeNamed(label, slices)?.shows ?? true
      if (chart.getDataVisibility(i) !== shows) chart.toggleDataVisibility(i)
    })
    chart.update()
  }

  // Taken out of the list, so two of the same name each get their own.
  #takeNamed(name, list) {
    const place = list.findIndex(({ label }) => String(label) === String(name))
    return place === -1 ? undefined : list.splice(place, 1)[0]
  }
}
