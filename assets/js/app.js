// If you want to use Phoenix channels, run `mix help phx.gen.channel`
// to get started and then uncomment the line below.
// import "./user_socket.js"

// You can include dependencies in two ways.
//
// The simplest option is to put them in assets/vendor and
// import them using relative paths:
//
//     import "../vendor/some-package.js"
//
// Alternatively, you can `npm install some-package --prefix assets` and import
// them using a path starting with the package name:
//
//     import "some-package"
//

// Include phoenix_html to handle method=PUT/DELETE in forms and buttons.
import "phoenix_html"
import { bindNavbarHamburger } from "./menu"
// Establish Phoenix Socket and LiveView configuration.
import { Socket } from "phoenix"
import { LiveSocket } from "phoenix_live_view"
import { TagInput } from "./tag_input"
import { ReloadPage } from "./reload_page"
import { bindImageFallback } from "./image_fallback"

let Hooks = {};
Hooks.NavbarMenu = {
  mounted() {
    bindNavbarHamburger(this.el)
  }
}

Hooks.TagInput = TagInput
Hooks.ReloadPage = ReloadPage

// The default manga filter of this browser is stored in a cookie. The server pushes
// updates, and the raw value is sent back on every LiveView join (including live navigation).
const FILTER_BASE_COOKIE = "filter_base"

const readCookie = (name) => {
  const entry = document.cookie.split("; ").find(c => c.startsWith(`${name}=`))
  return entry ? entry.slice(name.length + 1) : null
}

window.addEventListener("phx:filter_base", ({ detail }) => {
  const value = encodeURIComponent(detail.value)
  document.cookie = `${FILTER_BASE_COOKIE}=${value}; path=/; max-age=31536000; SameSite=Lax`
})

let csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
let liveSocket = new LiveSocket("/live", Socket, {
  params: () => ({ _csrf_token: csrfToken, filter_base: readCookie(FILTER_BASE_COOKIE) }),
  hooks: Hooks
})

// Lets a button fill in an input as if the user typed the value
window.addEventListener("mw:set-value", ({ target, detail }) => {
  target.value = detail.value
  target.dispatchEvent(new Event("input", { bubbles: true }))
})

// Show the loading bar on live navigation that takes a while
let pageLoadingTimer
window.addEventListener("phx:page-loading-start", () => {
  clearTimeout(pageLoadingTimer)
  pageLoadingTimer = setTimeout(() => document.documentElement.classList.add("page-loading"), 300)
})
window.addEventListener("phx:page-loading-stop", () => {
  clearTimeout(pageLoadingTimer)
  document.documentElement.classList.remove("page-loading")
})

bindImageFallback()

// connect if there are any LiveViews on the page
liveSocket.connect()

// expose liveSocket on window for web console debug logs and latency simulation:
// >> liveSocket.enableDebug()
// >> liveSocket.enableLatencySim(1000)  // enabled for duration of browser session
// >> liveSocket.disableLatencySim()
window.liveSocket = liveSocket

