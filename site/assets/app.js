// 滚动渐入
const io = new IntersectionObserver((entries) => {
	entries.forEach((e) => {
		if (e.isIntersecting) {
			e.target.classList.add("in");
			io.unobserve(e.target);
		}
	});
}, { threshold: 0.12 });

document.querySelectorAll(".reveal").forEach((el) => io.observe(el));

// 英雄背景随滚动轻微平移
const bg = document.querySelector(".hero-bg");
const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
const isNarrow = () => window.innerWidth < 900;
const onScroll = () => {
	if (!bg) return;
	if (reduceMotion || isNarrow()) {
		bg.style.transform = "";
		return;
	}
	bg.style.transform = `translateY(${window.scrollY * 0.25}px)`;
};
onScroll();
window.addEventListener("scroll", onScroll, { passive: true });
window.addEventListener("resize", onScroll);
