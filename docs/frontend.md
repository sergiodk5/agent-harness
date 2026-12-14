# Frontend

## Rendering and state
- **Give list items keys from your data**, such as a database ID. An array index changes meaning when the list is sorted, filtered, or edited, so typed input can end up on the wrong row. A key created during render (`Math.random()`) rebuilds the row every time.
- **Know how your framework tracks changes before you copy state.** A copied reactive object is often plain data that no longer updates the screen. To combine options with defaults, build a new object so the defaults stay untouched.
- **Read reactive values the way the framework documents** (for example `.value` on a Vue ref in script code). Forgetting it often gives you `undefined` instead of an error.
- **After an `await`, check that the result is still wanted.** The user may have left the page or typed something newer. Cancel the old request (`AbortController`) or ignore its answer.
- **Treat optional parts of a response as missing until proven present**, above all in code that runs at startup, where one error blanks the whole app.

## Components and design system
- **Build from the project's own components.** They already handle focus, keyboard, hover, and disabled behavior, which is easy to miss in a one-off control. If the project wraps a UI library, import the wrapper.
- **When you wrap a component, pass through what callers need**: ARIA attributes, test IDs, events, and refs. Test that they arrive on the real element.
- **Learn a library component's default behavior before overriding it** (focus handling, closing on outside click), and change it only where it's wrong.
- **Style third-party components through their theming API.** Their internal class names can change in any release.
- **Use design tokens for colors, spacing, and type.** Check that a token exists: an undefined CSS variable makes the declaration invalid without an error.

## Accessibility
- **Icon-only controls need an accessible name.**
- **Write `type="button"` on buttons that don't submit.** Without a `type`, a button in a form submits it.
- **Every interactive element is keyboard reachable** and has a visible focus state.

## i18n
- **In a translated app, no user-facing text is written in the component.** That includes `aria-label`, `title`, and error messages.
- **Translate whole sentences with named placeholders**, not fragments joined in code. Other languages order words and punctuation differently, and plurals need the library's plural support.
- **Check translations in CI**: missing keys, and placeholders that don't match the code.

## Security
- **No raw-HTML sinks for user or AI content** without a sanitizer. Allow only `http(s)` URLs in user-supplied links. See `security.md`.
