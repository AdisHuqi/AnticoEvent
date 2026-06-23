const slides = Array.from(document.querySelectorAll(".slide"));
const counter = document.querySelector("#counter");
const prev = document.querySelector("#prev");
const next = document.querySelector("#next");
let current = getInitialSlide();

function getInitialSlide() {
  const value = Number(window.location.hash.replace("#", "").replace("slide-", ""));
  return Number.isInteger(value) && value >= 1 && value <= slides.length ? value - 1 : 0;
}

function showSlide(index) {
  current = (index + slides.length) % slides.length;

  slides.forEach((slide, slideIndex) => {
    slide.classList.toggle("active", slideIndex === current);
  });

  counter.textContent = `${current + 1} / ${slides.length}`;
  document.title = `${current + 1}. ${slides[current].dataset.title} - AnticoEvent`;

  const nextHash = `#${current + 1}`;
  if (window.location.hash !== nextHash) {
    history.replaceState(null, "", nextHash);
  }
}

prev.addEventListener("click", () => showSlide(current - 1));
next.addEventListener("click", () => showSlide(current + 1));

document.addEventListener("keydown", (event) => {
  if (event.key === "ArrowRight" || event.key === "PageDown" || event.key === " ") {
    event.preventDefault();
    showSlide(current + 1);
  }

  if (event.key === "ArrowLeft" || event.key === "PageUp") {
    event.preventDefault();
    showSlide(current - 1);
  }

  if (event.key === "Home") {
    showSlide(0);
  }

  if (event.key === "End") {
    showSlide(slides.length - 1);
  }
});

window.addEventListener("hashchange", () => showSlide(getInitialSlide()));

showSlide(current);
