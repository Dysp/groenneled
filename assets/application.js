import { createIcons, ArrowUpRight, ArrowDown, ArrowLeft, ArrowRight, ClipboardList, Hammer, Handshake, KeyRound, Menu, Siren, X } from 'lucide';

createIcons({ icons: { ArrowUpRight, ArrowDown, ArrowLeft, ArrowRight, ClipboardList, Hammer, Handshake, KeyRound, Menu, Siren, X }, attrs: { 'aria-hidden': 'true', 'stroke-width': 1.5 } });
document.documentElement.classList.add('has-motion');

const galleryControls = document.querySelector('.villa-controls');
if (galleryControls) {
  const views = document.querySelectorAll('.villa-views img');
  let current = 0;
  galleryControls.hidden = false;
  galleryControls.querySelectorAll('[data-step]').forEach((button) => {
    button.addEventListener('click', () => {
      current = (current + Number(button.dataset.step) + views.length) % views.length;
      views.forEach((view, index) => view.setAttribute('aria-hidden', String(current !== index)));
      galleryControls.querySelector('[data-current]').textContent = String(current + 1).padStart(2, '0');
      galleryControls.style.setProperty('--position', `${current * 100}%`);
    });
  });
}

const menuButton = document.querySelector('[data-menu-button]');
const menu = document.querySelector('[data-mobile-menu]');

if (menuButton && menu) {
  const closeMenu = () => {
    menuButton.setAttribute('aria-expanded', 'false');
    menuButton.setAttribute('aria-label', 'Åbn menu');
  };

  menuButton.addEventListener('click', () => {
    const opening = menuButton.getAttribute('aria-expanded') === 'false';
    menuButton.setAttribute('aria-expanded', String(opening));
    menuButton.setAttribute('aria-label', opening ? 'Luk menu' : 'Åbn menu');
  });

  document.addEventListener('click', (event) => {
    if (!menuButton.contains(event.target)) closeMenu();
  });
  menu.closest('header').addEventListener('focusout', (event) => {
    if (event.relatedTarget && !event.currentTarget.contains(event.relatedTarget)) closeMenu();
  });

  document.addEventListener('keydown', (event) => {
    if (event.key === 'Escape' && menuButton.getAttribute('aria-expanded') === 'true') {
      closeMenu();
      menuButton.focus();
    }
  });
}

const showcaseContent = {
  terrasse: {
    image: '/images/terasse_ai.png',
    alt: 'Visuel reference på en træterrasse',
    eyebrow: 'Uderum & mere plads',
    title: 'En terrasse, der hører til huset.',
    copy: 'Materialer, niveauer og overgange bliver tænkt sammen, så uderummet føles naturligt forbundet med hjemmet.',
    href: '#section-0',
    link: 'Se terrasse & tilbygning',
    details: [
      { x: 55, y: 66, title: 'Terrassebrædder', text: 'Træsort og overfladebehandling har betydning for både udtryk, holdbarhed og vedligeholdelse.' },
      { x: 39, y: 84, title: 'Trin og niveauer', text: 'Trin tilpasses højdeforskelle og adgang, så overgangen til haven bliver behagelig at bruge.' },
      { x: 58, y: 45, title: 'Overgang til huset', text: 'Højde og afstand ved facaden planlægges med omtanke for vandafledning og husets konstruktion.' }
    ]
  },
  gulv: {
    image: '/images/gulv_ai.png',
    alt: 'Visuel reference på et trægulv',
    eyebrow: 'Rammerne om hverdagen',
    title: 'Et gulv, der samler rummet.',
    copy: 'Materialer og udførelse tilpasses rummet, så gulvet både er smukt og passer til hverdagen.',
    href: '/gulv-loft/#section-1',
    link: 'Se gulvløsninger',
    details: [
      { x: 55, y: 76, title: 'Gulvets materiale', text: 'Træ, parket og laminat har forskellige egenskaber. Valget afhænger blandt andet af slid og vedligeholdelse.' },
      { x: 77, y: 52, title: 'Kanter og fodlister', text: 'En passende afstand til vægge giver gulvet plads til at bevæge sig og kan dækkes af fodlister.' },
      { x: 35, y: 64, title: 'Læggeretning', text: 'Bræddernes retning påvirker rummets udtryk og planlægges sammen med underlag og lysindfald.' }
    ]
  },
  loft: {
    image: '/images/loft_ai.png',
    alt: 'Visuel reference på et loft med synlige bjælker og ovenlys',
    eyebrow: 'Rammerne om hverdagen',
    title: 'Et loft med plads til lys.',
    copy: 'Loftets udtryk og detaljer er med til at skabe et rum, der føles rigtigt at være i.',
    href: '/gulv-loft/#section-2',
    link: 'Se loftsløsninger',
    details: [
      { x: 32, y: 18, title: 'Synlige bjælker', text: 'Synligt træ kan give loftet karakter. Konstruktion og overflade tilpasses det eksisterende rum.' },
      { x: 72, y: 31, title: 'Ovenlys', text: 'Ovenlys bringer dagslys ind i rummet. Placering og inddækning skal passe til tagets konstruktion.' },
      { x: 52, y: 52, title: 'Skrå loftflader', text: 'Beklædning, isolering og afslutninger omkring skråvægge tænkes sammen for et gennemført resultat.' }
    ]
  },
  kokken: {
    image: '/images/kokken_ai.png',
    alt: 'Visuel reference på et køkken med køkkenø',
    eyebrow: 'Hjemmets hjerte',
    title: 'Skarpe linjer. Rolige overgange.',
    copy: 'Et velfungerende køkken begynder med præcis montering og valg, der passer til rummets rytme og hverdagens behov.',
    href: '#section-0',
    link: 'Se køkken',
    details: [
      { x: 57, y: 30, title: 'Skabe og fronter', text: 'Præcis opmåling og justering hjælper skabene med at stå i vater og giver ensartede fuger.' },
      { x: 57, y: 58, title: 'Bordplade', text: 'Materiale og samlinger vælges efter køkkenets brug, og udskæringer til vask og udstyr tilpasses nøje.' },
      { x: 32, y: 72, title: 'Køkkenø', text: 'Plads omkring køkkenøen er vigtig for adgang, opbevaring og en god arbejdsgang.' }
    ]
  },
  tag: {
    image: '/images/tag_ai.png',
    alt: 'Visuel reference på tag og tagkonstruktion',
    eyebrow: 'Tryghed over hovedet',
    title: 'Detaljer, der står imod vejret.',
    copy: 'Tagets materialer og afslutninger skal fungere som en helhed og passe til husets udtryk.',
    href: '#section-0',
    link: 'Se tag & tagrenovering',
    details: [
      { x: 24, y: 30, title: 'Undertag', text: 'Undertaget indgår i beskyttelsen mod fugt under tagbelægningen og skal passe til den valgte tagløsning.' },
      { x: 43, y: 17, title: 'Taglægter', text: 'Lægternes dimensioner og afstand tilpasses tagmaterialet og den konkrete konstruktion.' },
      { x: 64, y: 52, title: 'Tagkonstruktion', text: 'Spær og samlinger bærer taget og planlægges efter bygningens forhold og gældende krav.' }
    ]
  }
};

const projectTabs = Array.from(document.querySelectorAll('[data-showcase]'));
const projectPanel = document.querySelector('#project-feature');
const detailButtons = Array.from(document.querySelectorAll('[data-detail-toggle]'));
const detailNote = document.querySelector('#detail-note');

function closeDetail() {
  if (!detailNote) return;
  detailNote.hidden = true;
  detailButtons.forEach((button) => button.setAttribute('aria-expanded', 'false'));
}

function selectShowcase(tab) {
  const content = showcaseContent[tab.dataset.showcase];
  if (!content || !projectPanel) return;

  projectTabs.forEach((item) => {
    const selected = item === tab;
    item.classList.toggle('is-active', selected);
    item.setAttribute('aria-selected', String(selected));
    item.tabIndex = selected ? 0 : -1;
  });

  const image = projectPanel.querySelector('[data-showcase-image]');
  if (!image.src.endsWith(content.image)) {
    image.classList.add('is-changing');
    const clearTransition = () => image.classList.remove('is-changing');
    image.addEventListener('load', clearTransition, { once: true });
    image.addEventListener('error', clearTransition, { once: true });
    image.srcset = content.image.replace(/\.png$/, '.webp');
    image.src = content.image;
  }
  image.alt = content.alt;
  projectPanel.setAttribute('aria-labelledby', tab.id);
  closeDetail();
  detailButtons.forEach((button, index) => {
    const detail = content.details[index];
    button.style.setProperty('--pin-x', `${detail.x}%`);
    button.style.setProperty('--pin-y', `${detail.y}%`);
    button.setAttribute('aria-label', `Vis detalje om ${detail.title.toLowerCase()}`);
  });
}

projectTabs.forEach((tab, index) => {
  tab.addEventListener('click', () => selectShowcase(tab));
  tab.addEventListener('keydown', (event) => {
    const direction = event.key === 'ArrowRight' ? 1 : event.key === 'ArrowLeft' ? -1 : 0;
    if (!direction && event.key !== 'Home' && event.key !== 'End') return;
    event.preventDefault();
    const nextIndex = event.key === 'Home'
      ? 0
      : event.key === 'End'
        ? projectTabs.length - 1
        : (index + direction + projectTabs.length) % projectTabs.length;
    projectTabs[nextIndex].focus();
    selectShowcase(projectTabs[nextIndex]);
  });
});

detailButtons.forEach((button, index) => {
  button.addEventListener('click', () => {
    const opening = button.getAttribute('aria-expanded') !== 'true';
    closeDetail();
    if (!opening) return;
    const selectedTab = projectTabs.find((tab) => tab.getAttribute('aria-selected') === 'true');
    const detail = showcaseContent[selectedTab.dataset.showcase].details[index];
    detailNote.querySelector('[data-detail-title]').textContent = detail.title;
    detailNote.querySelector('[data-detail-text]').textContent = detail.text;
    button.setAttribute('aria-expanded', 'true');
    detailNote.hidden = false;
  });
});

if (detailNote) {
  detailNote.querySelector('[data-detail-close]').addEventListener('click', closeDetail);
  document.addEventListener('keydown', (event) => {
    if (event.key !== 'Escape' || detailNote.hidden) return;
    const activeButton = detailButtons.find((button) => button.getAttribute('aria-expanded') === 'true');
    closeDetail();
    if (activeButton) activeButton.focus();
  });
}

if (projectTabs.length && projectPanel) selectShowcase(projectTabs.find((tab) => tab.getAttribute('aria-selected') === 'true'));

const buildStory = document.querySelector('[data-build-story]');

if (buildStory && !navigator.connection?.saveData && window.matchMedia('(prefers-reduced-motion: no-preference) and (min-height: 30rem)').matches) {
  const video = buildStory.querySelector('video');
  const steps = Array.from(buildStory.querySelectorAll('[data-build-step]'));
  const clamp = (value) => Math.min(1, Math.max(0, value));
  let time = 0;
  let frame = 0;

  const render = () => {
    frame = 0;
    const { top, height } = buildStory.getBoundingClientRect();
    const viewport = window.innerHeight;
    const progress = clamp(-top / (height - viewport));
    const lead = viewport * 0.5;
    const target = clamp((progress - 0.4) / 0.55) * Math.max(0, (video.duration || 0) - 0.05);
    time += (target - time) * 0.2;
    if (Math.abs(target - time) < 0.01) time = target;

    buildStory.style.setProperty('--draw', clamp((lead - top) / (lead + (height - viewport) * 0.2)));
    buildStory.style.setProperty('--paper', 1 - clamp((progress - 0.24) / 0.1));
    buildStory.style.setProperty('--lines', 1 - clamp((progress - 0.35) / 0.06));
    buildStory.style.setProperty('--progress', progress);
    const active = steps.filter((step) => progress >= Number(step.dataset.buildStep)).pop();
    steps.forEach((step) => step.classList.toggle('is-active', step === active));

    const stale = Math.abs(video.currentTime - time) > 0.02;
    if (stale && !video.seeking && video.readyState) video.currentTime = time;
    if (time !== target) schedule();
  };
  const schedule = () => {
    frame ||= requestAnimationFrame(render);
  };

  buildStory.classList.add('is-scrubbed');
  video.controls = false;
  new IntersectionObserver(([entry], observer) => {
    if (!entry.isIntersecting) return;
    observer.disconnect();
    video.preload = 'auto';
    video.load();
  }, { rootMargin: '100% 0px' }).observe(buildStory);
  ['loadedmetadata', 'seeked'].forEach((event) => video.addEventListener(event, schedule));
  window.addEventListener('scroll', schedule, { passive: true });
  window.addEventListener('resize', schedule);
  render();
}

const workload = document.querySelector('[data-workload]');

if (workload && window.matchMedia('(prefers-reduced-motion: no-preference)').matches) {
  const stage = workload.querySelector('[data-workload-stage]');
  const face = workload.querySelector('.workload__badge');
  const chips = Array.from(workload.querySelectorAll('.workload__chip'));
  const clamp = (value, min = 0, max = 1) => Math.min(max, Math.max(min, value));
  let frame = 0;

  const render = () => {
    frame = 0;
    const { top, height } = stage.getBoundingClientRect();
    // Ordering runs while the stage's centre travels from 95% to 55% of the viewport height.
    const done = window.innerHeight * 0.55;
    const span = window.innerHeight * 0.4;
    const chaos = clamp((top + height / 2 - done) / span);
    workload.style.setProperty('--chaos', chaos.toFixed(3));
    workload.style.setProperty('--person-chaos', (1 - clamp((1 - chaos - 0.2) / 0.8)).toFixed(3));
  };
  const schedule = () => {
    frame ||= requestAnimationFrame(render);
  };

  // Each task flies from its ordered place to a scattered spot around the person.
  const scatter = () => {
    workload.style.setProperty('--chaos', 0);
    const area = stage.getBoundingClientRect();
    const person = face.getBoundingClientRect();
    const centerX = person.left - area.left + person.width / 2;
    const centerY = person.top - area.top + person.height / 2;
    chips.forEach((chip, index) => {
      const box = chip.getBoundingClientRect();
      const angle = index * 2.39996;
      const reach = 0.55 + ((index * 37) % 10) / 22;
      const x = clamp(centerX + Math.cos(angle) * reach * area.width * 0.46 - box.width / 2, 8, area.width - box.width - 8);
      const y = clamp(centerY + Math.sin(angle) * reach * area.height * 0.5 - box.height / 2, 8, area.height - box.height - 8);
      chip.style.setProperty('--dx', x - (box.left - area.left));
      chip.style.setProperty('--dy', y - (box.top - area.top));
      chip.style.setProperty('--r', ((index * 53) % 31) - 15);
    });
    render();
  };

  new ResizeObserver(scatter).observe(stage);
  document.fonts?.ready.then(scatter);
  window.addEventListener('scroll', schedule, { passive: true });
  scatter();
}

document.querySelectorAll('.faq-list details').forEach((details) => {
  const answer = details.querySelector('.faq-answer');
  let animation;

  details.querySelector('summary').addEventListener('click', (event) => {
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    event.preventDefault();
    const opening = !details.open || details.classList.contains('is-closing');
    // Start from the current height, so a click during an animation turns it around.
    const from = details.open ? answer.offsetHeight : 0;
    const opacity = details.open ? getComputedStyle(answer).opacity : 0;
    animation?.cancel();
    details.open = true;
    details.classList.toggle('is-closing', !opening);
    animation = answer.animate(
      { height: [`${from}px`, `${opening ? answer.scrollHeight : 0}px`], opacity: [opacity, opening ? 1 : 0] },
      { duration: 550, easing: 'cubic-bezier(.4, 0, .2, 1)', fill: 'forwards' }
    );
    animation.onfinish = () => {
      details.open = opening;
      details.classList.remove('is-closing');
      animation.cancel();
    };
  });
});

const revealItems = document.querySelectorAll('[data-reveal]');

if ('IntersectionObserver' in window) {
  const revealObserver = new IntersectionObserver((entries, observer) => {
    entries.forEach((entry) => {
      if (!entry.isIntersecting) return;
      entry.target.classList.add('is-visible');
      observer.unobserve(entry.target);
    });
  }, { threshold: 0.12, rootMargin: '0px 0px -36px 0px' });

  revealItems.forEach((item) => revealObserver.observe(item));
} else {
  revealItems.forEach((item) => item.classList.add('is-visible'));
}

