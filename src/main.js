import "./style.css";

const state = { query: "", category: "الكل" };
const titles = [
  { title: "موسم الجيمر", genre: "أكشن", status: "مستمر", chapter: "الفصل 12", accent: "red", description: "حين تتحول المنافسة إلى معركة من أجل العالم." },
  { title: "حارس الظلال", genre: "فانتازيا", status: "مستمر", chapter: "الفصل 08", accent: "violet", description: "رحلة حارس يكتشف سر المملكة المنسية." },
  { title: "مدينة الرماد", genre: "مغامرة", status: "مكتمل", chapter: "الفصل 24", accent: "gold", description: "أبطال يبحثون عن الأمل خلف أسوار المدينة." },
  { title: "أسطورة التنين", genre: "فانتازيا", status: "مستمر", chapter: "الفصل 05", accent: "blue", description: "قوة قديمة تعود لتختبر شجاعة جيل جديد." },
  { title: "آخر محارب", genre: "أكشن", status: "مستمر", chapter: "الفصل 16", accent: "green", description: "محارب وحيد يقف في وجه جيش لا ينتهي." },
  { title: "بوابة الزمن", genre: "خيال علمي", status: "مستمر", chapter: "الفصل 03", accent: "pink", description: "خطوة واحدة تفصل الحاضر عن مستقبل مجهول." }
];

function card(item) {
  return `<article class="manga-card">
    <div class="cover cover--${item.accent}">
      <span class="cover-mark">W.G</span><span class="cover-symbol">✦</span>
      <span class="cover-title">${item.title}</span>
      <span class="cover-bottom">MANGA COLLECTION</span>
    </div>
    <div class="card-info">
      <div class="card-meta"><span>${item.genre}</span><span class="status">${item.status}</span></div>
      <h3>${item.title}</h3><p>${item.description}</p>
      <div class="card-footer"><span>${item.chapter}</span><button class="read-button" data-title="${item.title}">اقرأ الآن <span>←</span></button></div>
    </div>
  </article>`;
}

function render() {
  const categories = ["الكل", "أكشن", "فانتازيا", "مغامرة", "خيال علمي"];
  const filtered = titles.filter(x => (state.category === "الكل" || x.genre === state.category) && (x.title.includes(state.query) || x.description.includes(state.query)));
  document.querySelector("#app").innerHTML = `
    <header class="topbar"><a class="brand" href="#"><span class="brand-icon">W</span><span>W.G <b>MANGA</b></span></a>
      <nav><a class="active" href="#home">الرئيسية</a><a href="#library">استكشاف</a><a href="#latest">أحدث الفصول</a><a href="#about">عن الموقع</a></nav>
      <div class="header-actions"><button class="icon-button" aria-label="المفضلة">♡</button><button class="login-button" id="login">تسجيل الدخول</button></div>
    </header>
    <main id="home">
      <section class="hero"><div class="hero-glow"></div><div class="hero-copy"><span class="eyebrow">مرحبًا بك في عالم W.G</span><h1>قصتك القادمة<br/><em>تبدأ من هنا.</em></h1><p>اكتشف عوالم جديدة، أبطالًا لا يُنسون، وفصولًا تأخذك إلى ما وراء الخيال.</p><a class="primary-button" href="#library">استكشف المانجا <span>←</span></a><div class="hero-stats"><div><b>مجاني</b><small>القراءة للجميع</small></div><div><b>متجدد</b><small>فصول وقصص جديدة</small></div><div><b>عربي + EN</b><small>تجربة بلغتين</small></div></div></div>
      <div class="hero-art"><div class="orbit orbit-one"></div><div class="orbit orbit-two"></div><div class="hero-monogram">W.G<span>MANGA</span></div><div class="hero-caption">YOUR NEXT<br/>ADVENTURE</div></div></section>
      <section class="library section" id="library"><div class="section-heading"><div><span class="eyebrow">مكتبة القصص</span><h2>اكتشف عالمك</h2></div><label class="search"><span>⌕</span><input id="search" placeholder="ابحث عن مانجا..." value="${state.query}"/></label></div>
        <div class="filters">${categories.map(c => `<button class="filter ${state.category===c?"selected":""}" data-category="${c}">${c}</button>`).join("")}</div>
        <div class="manga-grid">${filtered.length ? filtered.map(card).join("") : '<p class="empty">لا توجد نتائج مطابقة لبحثك.</p>'}</div>
      </section>
      <section class="join section" id="about"><div><span class="eyebrow">مجتمع القراء</span><h2>كل فصل يفتح عالمًا جديدًا.</h2><p>منصة تجمع محبي المانجا والقصص المصورة في مكان واحد.</p></div><a class="primary-button" href="#library">ابدأ القراءة <span>←</span></a></section>
    </main>
    <footer><a class="brand" href="#"><span class="brand-icon">W</span><span>W.G <b>MANGA</b></span></a><span>© 2026 W.G MANGA — جميع الحقوق محفوظة.</span><span>واجهة تجريبية أولية</span></footer>
    <div class="toast" id="toast" role="status"></div>`;
  document.querySelector("#search").addEventListener("input", e => { state.query=e.target.value; renderPreservingSearch(); });
  document.querySelectorAll("[data-category]").forEach(b=>b.addEventListener("click",()=>{state.category=b.dataset.category;render();}));
  document.querySelectorAll(".read-button").forEach(b=>b.addEventListener("click",()=>notify("سيتم تفعيل قارئ الفصول عند إضافة محتوى المانجا.")));
  document.querySelector("#login").addEventListener("click",()=>notify("نظام الحسابات قيد التجهيز في المرحلة التالية."));
}
function renderPreservingSearch(){ const input=document.querySelector("#search"); const pos=input.selectionStart; render(); const next=document.querySelector("#search"); next.focus(); next.setSelectionRange(pos,pos); }
function notify(message){ const el=document.querySelector("#toast"); el.textContent=message; el.classList.add("show"); setTimeout(()=>el.classList.remove("show"),2600); }
render();