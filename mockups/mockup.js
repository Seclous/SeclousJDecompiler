// Mockup chrome only: prev/next navigation + light/dark toggle. Not part of the app design.
(() => {
  const groups = {
    layout: [
      ['1-classic-ide.html', 'Classic IDE'],
      ['2-rail-master-detail.html', 'Navigation rail'],
      ['3-dashboard.html', 'Dashboard first'],
      ['4-miller-columns.html', 'Miller columns'],
      ['5-search-first.html', 'Search first'],
      ['6-inventory-table.html', 'Inventory table'],
    ],
    drill: [
      ['3-dashboard.html', 'Overview'],
      ['d1-archives.html', 'Archives tab'],
      ['d2-archive-detail.html', 'Archive detail'],
      ['d3-class-view.html', 'Class view'],
      ['d4-classes.html', 'Classes tab'],
      ['d5-dependencies.html', 'Dependencies tab'],
      ['d6-findings.html', 'Findings tab'],
    ],
  };
  let theme = 'light';
  try { theme = localStorage.getItem('mockTheme') || 'light'; } catch (_) {}
  document.documentElement.dataset.theme = theme;

  addEventListener('DOMContentLoaded', () => {
    const file = location.pathname.split('/').pop();
    // The dashboard belongs to both sets; drill-down pages and links from them use ?d.
    const group = file.startsWith('d') || location.search.includes('d') ? 'drill' : 'layout';
    const pages = groups[group];
    const idx = Math.max(0, pages.findIndex(([f]) => f === file));
    const q = group === 'drill' ? '?d' : '';
    const prev = pages[(idx + pages.length - 1) % pages.length];
    const next = pages[(idx + 1) % pages.length];
    const label = group === 'drill' ? 'Drill-down' : 'Mockup';
    const nav = document.createElement('div');
    nav.className = 'mock-nav';
    nav.innerHTML =
      `<span>${label} ${idx + 1}/${pages.length} · <b>${pages[idx][1]}</b></span>` +
      `<a href="${prev[0]}${q}">‹</a><a href="index.html">All</a><a href="${next[0]}${q}">›</a>` +
      `<button type="button">◐ Theme</button>`;
    nav.querySelector('button').onclick = () => {
      theme = theme === 'dark' ? 'light' : 'dark';
      document.documentElement.dataset.theme = theme;
      try { localStorage.setItem('mockTheme', theme); } catch (_) {}
    };
    document.body.appendChild(nav);
  });
})();
