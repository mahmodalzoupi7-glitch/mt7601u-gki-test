'use strict';

const input = document.getElementById('audit-input');
const analyzeButton = document.getElementById('analyze-button');
const clearButton = document.getElementById('clear-button');
const results = document.getElementById('results');
const summaryGrid = document.getElementById('summary-grid');
const details = document.getElementById('details');

function splitSections(text) {
  const sections = [];
  let current = { title: 'المخرجات', lines: [] };
  for (const line of text.split(/\r?\n/)) {
    const heading = line.match(/^===\s*(.*?)\s*===$/);
    if (heading) {
      if (current.lines.length || sections.length === 0) sections.push(current);
      current = { title: heading[1], lines: [] };
    } else {
      current.lines.push(line);
    }
  }
  if (current.lines.length || sections.length === 0) sections.push(current);
  return sections;
}

function valueFrom(sections, sectionName, key) {
  const section = sections.find((item) => item.title.toUpperCase() === sectionName);
  if (!section) return '';
  const line = section.lines.find((entry) => entry.startsWith(`${key}:`));
  return line ? line.slice(key.length + 1).trim() : '';
}

function countMatching(sections, sectionName, pattern) {
  const section = sections.find((item) => item.title.toUpperCase() === sectionName);
  if (!section) return 0;
  return section.lines.filter((line) => pattern.test(line)).length;
}

function makeCard(label, value, note) {
  const card = document.createElement('article');
  card.className = 'summary-card';
  const labelNode = document.createElement('div');
  labelNode.className = 'summary-label';
  labelNode.textContent = label;
  const valueNode = document.createElement('div');
  valueNode.className = 'summary-value';
  valueNode.textContent = value || 'غير محدد';
  card.append(labelNode, valueNode);
  if (note) {
    const noteNode = document.createElement('div');
    noteNode.className = 'summary-sub';
    noteNode.textContent = note;
    card.append(noteNode);
  }
  return card;
}

function analyze() {
  const text = input.value.trim();
  if (!text) {
    input.focus();
    return;
  }

  const sections = splitSections(text);
  const model = valueFrom(sections, 'SYSTEM', 'device');
  const android = valueFrom(sections, 'SYSTEM', 'android_release');
  const kernel = valueFrom(sections, 'SYSTEM', 'kernel');
  const interfaceCount = countMatching(sections, 'NETWORK', /^interface:\s*/);
  const usbCount = countMatching(sections, 'USB', /^usb_device:\s*/);
  const wifiListed = sections.some((section) => section.title.toUpperCase() === 'NETWORK' && section.lines.some((line) => /^\s*\*?\s*Interface\s+/i.test(line)));

  summaryGrid.replaceChildren(
    makeCard('الجهاز والنظام', model || 'بيانات الجهاز', android ? `Android ${android}` : 'إصدار النظام غير موجود'),
    makeCard('واجهات الشبكة', String(interfaceCount), wifiListed ? 'تظهر واجهة في مخرجات iw' : 'عدد واجهات sysfs الظاهرة'),
    makeCard('أجهزة USB', String(usbCount), usbCount ? 'أجهزة ذات VID/PID في sysfs' : 'لم يظهر جهاز USB بمعرّف VID/PID')
  );
  if (kernel) summaryGrid.append(makeCard('إصدار النواة', kernel, 'كما أبلغ uname'));

  details.replaceChildren();
  for (const section of sections) {
    const wrapper = document.createElement('section');
    wrapper.className = 'detail-section';
    const title = document.createElement('h4');
    title.textContent = section.title;
    const pre = document.createElement('pre');
    pre.textContent = section.lines.join('\n').trim() || '(لا توجد أسطر)';
    wrapper.append(title, pre);
    details.append(wrapper);
  }

  results.hidden = false;
  results.scrollIntoView({ behavior: 'smooth', block: 'start' });
}

analyzeButton.addEventListener('click', analyze);
clearButton.addEventListener('click', () => {
  input.value = '';
  results.hidden = true;
  summaryGrid.replaceChildren();
  details.replaceChildren();
  input.focus();
});
input.addEventListener('keydown', (event) => {
  if ((event.ctrlKey || event.metaKey) && event.key === 'Enter') analyze();
});
