import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["body"]

  use(event) {
    event.preventDefault()
    const text = event.currentTarget.dataset.savedAnswerBody || ""
    const body = this.bodyTarget
    const current = body.value.trim()
    body.value = current ? `${current}\n\n${text}` : text
    body.focus()
    body.dispatchEvent(new Event("input", { bubbles: true }))
  }
}
