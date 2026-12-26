// Reloads a page whose styles and scripts are outdated after a deploy.
// The element with this hook is a message with a reload link. It stays on the page
// when a form was edited, so that the typed text is not lost.
let editedForm = null
window.addEventListener("input", ({ target }) => {
  if (target.form) editedForm = target.form
}, true)

// a page that has just loaded and is still outdated won't be fixed by another reload
const JUST_LOADED_MS = 10_000

const ReloadPage = {
  mounted() {
    if (editedForm?.isConnected || performance.now() < JUST_LOADED_MS) return
    // on live navigation the url is updated after the hooks are mounted
    setTimeout(() => window.location.reload())
  }
}

export { ReloadPage }
