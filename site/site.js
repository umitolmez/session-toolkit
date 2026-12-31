// All visible text comes from the page, so both languages share this file.
document.documentElement.classList.add("js");

const demo = document.querySelector("#demo");
const picks = [...demo.querySelectorAll("input")];
const result = demo.querySelector(".result");

function item(tag, text, className) {
  const element = document.createElement(tag);
  element.textContent = text;
  if (className) element.className = className;
  return element;
}

function show(saidAll) {
  const chosen = picks.filter((pick) => pick.checked);
  if (!chosen.length) {
    result.replaceChildren(item("strong", demo.dataset.none));
    return;
  }
  const list = document.createElement("ul");
  chosen.forEach((pick) => list.append(item("li", pick.dataset.write)));
  result.replaceChildren(item("strong", demo.dataset.some), list);
  if (saidAll) result.append(item("p", demo.dataset.all, "note"));
}

picks.forEach((pick) => pick.addEventListener("change", () => show(false)));
demo.querySelector("[data-pick=all]").addEventListener("click", () => {
  // As in the plugin: "all" does not cover an item marked with a warning.
  picks.forEach((pick) => { pick.checked = !("warn" in pick.dataset); });
  show(true);
});
demo.querySelector("[data-pick=none]").addEventListener("click", () => {
  picks.forEach((pick) => { pick.checked = false; });
  show(false);
});
show(false);

document.querySelectorAll(".copy").forEach((button) => {
  const label = button.textContent;
  button.addEventListener("click", async () => {
    const code = button.parentElement.querySelector("pre");
    try {
      await navigator.clipboard.writeText(code.textContent.trim());
      button.textContent = button.dataset.done;
      setTimeout(() => { button.textContent = label; }, 1800);
    } catch {
      getSelection().selectAllChildren(code);
    }
  });
});
