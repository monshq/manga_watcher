// Keyboard handling of the tag input, the tags themselves are kept by the form component.
// LiveView doesn't touch the value of a focused input, so it is cleared here.
const TagInput = {
  mounted() {
    const input = this.el.querySelector("input[type=text]")

    input.addEventListener("keydown", (e) => {
      if (e.isComposing || (e.key !== "Enter" && e.key !== ",")) return
      // Enter on an empty input submits the form as usual
      if (input.value.trim() === "") return

      e.preventDefault()
      const event = e.key === "Enter" ? "pick_tag" : "add_tag"
      this.pushEventTo(this.el, event, { name: input.value })
      input.value = ""
    })

    // keep the focus (and the phone keyboard) while an option is clicked
    this.el.addEventListener("mousedown", (e) => {
      if (e.target.closest("[data-tag-option]")) e.preventDefault()
    })
    this.el.addEventListener("click", (e) => {
      if (!e.target.closest("[data-tag-option]")) return
      input.value = ""
      input.focus()
    })
  }
}

export { TagInput }
