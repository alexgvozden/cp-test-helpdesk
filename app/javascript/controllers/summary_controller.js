import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  copy(event) {
    event.preventDefault()
    const button = event.currentTarget
    const data = this.element.dataset
    const assignee = (data.summaryAssignee || "").trim() || "Unassigned"
    const lines = [
      `Request: ${data.summarySubject}`,
      `Customer: ${data.summaryCompany}`,
      `Machine: ${data.summaryMachine}`,
      `Assigned to: ${assignee}`,
      `Link: ${window.location.href}`
    ]

    this.writeToClipboard(lines.join("\n")).then(() => {
      this.confirmCopied(button)
    })
  }

  writeToClipboard(text) {
    if (navigator.clipboard && window.isSecureContext) {
      return navigator.clipboard.writeText(text)
    }

    const field = document.createElement("textarea")
    field.value = text
    field.setAttribute("readonly", "")
    field.style.position = "fixed"
    field.style.opacity = "0"
    document.body.appendChild(field)
    field.select()
    document.execCommand("copy")
    document.body.removeChild(field)
    return Promise.resolve()
  }

  confirmCopied(button) {
    const label = button.textContent
    button.textContent = "Copied"
    window.setTimeout(() => { button.textContent = label }, 1600)
  }
}
