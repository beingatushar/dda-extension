// popup.js - Loads profile data & files from profiles/<name>/ and executes form autofill in MAIN world

const profileSelect = document.getElementById('profileSelect');
const detectedBanner = document.getElementById('detectedBanner');
const profileDetailsList = document.getElementById('profileDetailsList');
const filesList = document.getElementById('filesList');
const profileStatusBadge = document.getElementById('profileStatusBadge');
const fillBtn = document.getElementById('fillBtn');
const refreshBtn = document.getElementById('refreshBtn');
const customFolderInput = document.getElementById('customFolderInput');
const addFolderBtn = document.getElementById('addFolderBtn');
const autoFillOnOpen = document.getElementById('autoFillOnOpen');
const statusBox = document.getElementById('statusBox');

const DEFAULT_PROFILES = [
  'tushar', 'preeti', 'pankaj', 'meera', 'tarun',
  'brijesh', 'sapna', 'sagari', 'bhumika', 'varun'
];

let currentProfileName = '';
let currentProfileData = null;
let currentLoadedFiles = {};
let referenceMemory = null;
let activeTabId = null;

function showStatus(msg, isError = false) {
  statusBox.style.display = 'block';
  statusBox.className = `status-box ${isError ? 'status-error' : 'status-success'}`;
  statusBox.textContent = msg;
}

function getMimeType(filename) {
  const ext = filename.split('.').pop().toLowerCase();
  const mimeMap = {
    pdf: 'application/pdf',
    png: 'image/png',
    jpg: 'image/jpeg',
    jpeg: 'image/jpeg'
  };
  return mimeMap[ext] || 'application/octet-stream';
}

function arrayBufferToBase64(buffer) {
  const bytes = new Uint8Array(buffer);
  const chunkSize = 0x8000;
  let binary = '';
  for (let i = 0; i < bytes.byteLength; i += chunkSize) {
    binary += String.fromCharCode.apply(null, bytes.subarray(i, i + chunkSize));
  }
  return btoa(binary);
}

async function checkProfileExists(folderName) {
  try {
    const res = await fetch(chrome.runtime.getURL(`profiles/${folderName}/data.json`), { cache: 'no-store' });
    return res.ok;
  } catch {
    return false;
  }
}

async function loadReferenceMemory() {
  if (referenceMemory) return referenceMemory;
  try {
    const res = await fetch(chrome.runtime.getURL('dda_reference_memory.json'), { cache: 'no-store' });
    if (res.ok) {
      referenceMemory = await res.json();
    }
  } catch (e) {
    console.warn('Could not load dda_reference_memory.json:', e);
  }
  return referenceMemory || {};
}

async function loadProfilesList() {
  let profiles = [...DEFAULT_PROFILES];
  try {
    const res = await fetch(chrome.runtime.getURL('profiles/profiles.json'), { cache: 'no-store' });
    if (res.ok) {
      const list = await res.json();
      if (Array.isArray(list) && list.length > 0) {
        profiles = list.map(p => String(p).trim().toLowerCase()).filter(Boolean);
      }
    }
  } catch (e) {
    console.warn('Using default profile list:', e);
  }

  const stored = await chrome.storage.local.get(['customProfiles', 'autoFillOnOpen']);
  if (Array.isArray(stored.customProfiles)) {
    for (const p of stored.customProfiles) {
      const clean = String(p).trim().toLowerCase();
      if (clean && clean !== 'sample_other' && !profiles.includes(clean)) {
        profiles.push(clean);
      }
    }
  }
  autoFillOnOpen.checked = Boolean(stored.autoFillOnOpen);
  return profiles;
}

async function detectPageUser(tabId) {
  try {
    const results = await chrome.scripting.executeScript({
      target: { tabId },
      func: () => {
        const profileAnchor = document.querySelector('#profile');
        const rawText = profileAnchor ? profileAnchor.textContent.trim() : '';
        const hasForm = Boolean(document.getElementById('applicantForm'));
        const firstNameInput = document.getElementById('applicant_first_name');
        const firstNameVal = firstNameInput ? firstNameInput.value.trim() : '';
        return { rawText, hasForm, firstNameVal };
      }
    });
    const res = results?.[0]?.result;
    if (res) {
      const { rawText, hasForm, firstNameVal } = res;
      let detectedName = '';
      if (rawText) {
        const match = rawText.match(/Hi\s*,\s*([A-Za-z0-9_-]+)/i);
        detectedName = match?.[1]
          ? match[1].trim().toLowerCase()
          : rawText.replace(/^Hi\s*,?\s*/i, '').trim().split(/\s+/)[0].toLowerCase();
      }
      if (!detectedName && firstNameVal) {
        detectedName = firstNameVal.split(/\s+/)[0].toLowerCase();
      }
      return { rawText, detectedName, hasForm };
    }
  } catch (e) {
    console.warn('Could not inspect active tab:', e);
  }
  return { rawText: '', detectedName: '', hasForm: false };
}

function buildFileMappings(data) {
  const fileMappings = [];
  const docs = data.documents || {};

  const photoFile = docs.photograph_file || data.photograph_file;
  const sigFile = docs.signature_file || data.signature_file;
  if (photoFile) fileMappings.push({ key: 'photograph', label: 'Photograph', file: photoFile });
  if (sigFile) fileMappings.push({ key: 'signature', label: 'Signature', file: sigFile });

  if (data.para_type === '1a') {
    if (String(docs.emp_id_card_certificate_type) === '1' && docs.emp_id_card_1a_file) {
      fileMappings.push({ key: 'emp_id_card_1a', label: 'Emp ID Card (1a)', file: docs.emp_id_card_1a_file });
    } else if (String(docs.emp_id_card_certificate_type) === '2' && docs.emp_certificate_1a_file) {
      fileMappings.push({ key: 'emp_certificate_1a', label: 'Employer Cert (1a)', file: docs.emp_certificate_1a_file });
    }
    if (String(docs.salary_slip_form_16_type) === '1' && docs.salary_slip_file) {
      fileMappings.push({ key: 'salary_slip', label: 'Salary Slip (1a)', file: docs.salary_slip_file });
    } else if (String(docs.salary_slip_form_16_type) === '2' && docs.form_16_file) {
      fileMappings.push({ key: 'form_16', label: 'Form 16 (1a)', file: docs.form_16_file });
    }
  } else if (data.para_type === '1b') {
    if (docs.professional_degree_certificate_file) {
      fileMappings.push({ key: 'professional_degree_certificate', label: 'Degree Cert (1b)', file: docs.professional_degree_certificate_file });
    }
    if (docs.income_tax_return_file) {
      fileMappings.push({ key: 'income_tax_return', label: 'ITR (1b)', file: docs.income_tax_return_file });
    }
    if (docs.pro_reg_Certificate_issued && docs.pro_reg_Certificate_issued_doc_file) {
      fileMappings.push({ key: 'pro_reg_Certificate_issued_doc', label: 'Prof Reg Cert (1b)', file: docs.pro_reg_Certificate_issued_doc_file });
    }
    if (String(docs.emp_id_card_certificate_1b) === '1' && docs.emp_id_card_1b_file) {
      fileMappings.push({ key: 'emp_id_card_1b', label: 'Emp ID Card (1b)', file: docs.emp_id_card_1b_file });
    } else if (String(docs.emp_id_card_certificate_1b) === '2' && docs.emp_certificate_1b_file) {
      fileMappings.push({ key: 'emp_certificate_1b', label: 'Employer Cert (1b)', file: docs.emp_certificate_1b_file });
    }
  }

  return fileMappings;
}

async function loadProfileFolder(folderName) {
  currentProfileName = folderName;
  currentProfileData = null;
  currentLoadedFiles = {};
  profileDetailsList.innerHTML = '';
  filesList.innerHTML = '';

  try {
    const refMem = await loadReferenceMemory();
    const dataUrl = chrome.runtime.getURL(`profiles/${folderName}/data.json`);
    const res = await fetch(dataUrl, { cache: 'no-store' });
    if (!res.ok) {
      throw new Error(`profiles/${folderName}/data.json not found`);
    }
    const data = await res.json();
    currentProfileData = data;

    const fullName = [data.applicant_first_name, data.applicant_middle_name, data.applicant_last_name]
      .filter(Boolean).join(' ') || folderName.toUpperCase();

    const catMap = refMem.applicant_categories_ref_category_id || {};
    const bankMap = refMem.banks_bank_id || {};
    const resolvedBankName = bankMap[String(data.bank_id)] || data.bank_name || data.bank_id;

    const requiredFields = [
      data.applicant_first_name,
      data.father_name,
      data.mother_name,
      data.dob,
      data.pan,
      data.aadhar,
      data.bank_id || data.bank_name,
      data.bank_account_number,
      data.ifsc_code,
      data.correspondence_address_district,
      data.correspondence_address_pin
    ];
    const isComplete = requiredFields.every(v => Boolean(v && String(v).trim()));

    const missingBadge = '<span style="color:#b91c1c">Missing</span>';
    profileDetailsList.innerHTML = `
      <div><strong>Name:</strong> ${fullName}</div>
      <div><strong>Father:</strong> ${data.father_name || missingBadge}</div>
      <div><strong>Category:</strong> ${catMap[String(data.ref_category_id)] || data.ref_category_id || '-'}</div>
      <div><strong>Bank:</strong> ${resolvedBankName ? `${resolvedBankName} (#${data.bank_id || '?'})` : missingBadge}</div>
      <div><strong>Bank A/c:</strong> ${data.bank_account_number || missingBadge}</div>
      <div><strong>IFSC:</strong> ${data.ifsc_code || missingBadge}</div>
      <div><strong>District:</strong> ${data.correspondence_address_district || missingBadge}</div>
      <div><strong>Pincode:</strong> ${data.correspondence_address_pin || missingBadge}</div>
    `;

    const fileMappings = buildFileMappings(data);
    let allFilesOk = true;

    for (const item of fileMappings) {
      const li = document.createElement('li');
      try {
        const fUrl = chrome.runtime.getURL(`profiles/${folderName}/${item.file}`);
        const fRes = await fetch(fUrl, { cache: 'no-store' });
        if (!fRes.ok) throw new Error('Missing');
        const buf = await fRes.arrayBuffer();
        const sizeKB = (buf.byteLength / 1024).toFixed(1);
        const isTooLarge = parseFloat(sizeKB) > 100;
        if (isTooLarge) allFilesOk = false;

        currentLoadedFiles[item.key] = {
          fileName: item.file.split('/').pop(),
          mimeType: getMimeType(item.file),
          base64: arrayBufferToBase64(buf),
          sizeKB
        };

        li.innerHTML = `<span>${item.label}: <code>${item.file}</code></span>
          <span class="${isTooLarge ? 'file-missing' : 'file-ok'}">${isTooLarge ? `⚠ >100KB (${sizeKB}KB)` : `✓ ${sizeKB} KB`}</span>`;
      } catch {
        allFilesOk = false;
        li.innerHTML = `<span>${item.label}: <code>${item.file}</code></span>
          <span class="file-missing">✗ Not found</span>`;
      }
      filesList.appendChild(li);
    }

    if (fileMappings.length === 0) {
      filesList.innerHTML = '<li><span>No eligibility document uploads needed</span></li>';
    }

    const badgeReady = isComplete && allFilesOk;
    profileStatusBadge.textContent = badgeReady ? `Ready (${folderName})` : 'Incomplete Data';
    profileStatusBadge.className = `badge ${badgeReady ? 'badge-ok' : 'badge-error'}`;
    fillBtn.textContent = `⚡ Fill DDA Form (${folderName.toUpperCase()})`;
    fillBtn.disabled = false;
    return true;
  } catch {
    profileStatusBadge.textContent = 'Missing JSON';
    profileStatusBadge.className = 'badge badge-error';
    profileDetailsList.innerHTML = `<div style="grid-column: 1 / -1; color:#b91c1c;">Could not load <code>profiles/${folderName}/data.json</code>.</div>`;
    fillBtn.disabled = true;
    return false;
  }
}

// Self-contained function injected into the DDA page's MAIN world
function fillDDAFormInMainWorld(rawData, filesMap, refMemory) {
  const data = Object.assign({}, rawData);
  refMemory = refMemory || {};

  const banksById = refMemory.banks_bank_id || {};
  const bankAliases = refMemory.bank_aliases || {};
  const ifscMap = refMemory.ifsc_prefix_to_bank_id || {};
  const stateAliases = refMemory.state_aliases || {};
  const districtAliases = refMemory.district_aliases || {};
  const categoryAliases = refMemory.category_aliases || {};
  const maritalAliases = refMemory.marital_aliases || {};
  const genderAliases = refMemory.gender_aliases || {};
  const boolAliases = refMemory.boolean_radio_aliases || {};

  const $ = window.jQuery || window.$;

  // Sanitizers matching DDA jQuery Validate rules
  const cleanAlphaNoSpace = v => String(v || '').toUpperCase().replace(/[^A-Z]/g, '');
  const cleanAlphaSpaces = v => String(v || '').toUpperCase().replace(/[^A-Z\s]/g, ' ').replace(/\s+/g, ' ').trim();
  const cleanAlnumNoSpace = v => String(v || '').toUpperCase().replace(/[^A-Z0-9]/g, '');
  const cleanDigits = v => String(v || '').replace(/\D+/g, '');
  const cleanAddress = v => String(v || '').toUpperCase().replace(/[@#$%^*:;"']/g, ' ').replace(/\s+/g, ' ').trim();

  // 1. Normalize all reference codes & aliases
  if (data.gender) {
    const gKey = String(data.gender).trim().toUpperCase();
    data.gender = genderAliases[gKey] || gKey;
  }
  if (data.marital_status) {
    const mKey = String(data.marital_status).trim().toUpperCase();
    data.marital_status = maritalAliases[mKey] || mKey;
  }
  if (data.ref_category_id) {
    const cKey = String(data.ref_category_id).trim().toUpperCase();
    data.ref_category_id = categoryAliases[cKey] || cKey;
  }

  // Resolve Bank ID via direct ID -> alias -> stripped name -> IFSC 4-char prefix
  const cleanIfsc = cleanAlnumNoSpace(data.ifsc_code);
  const rawBankId = String(data.bank_id || '').trim().toUpperCase();
  const rawBankName = String(data.bank_name || '').trim().toUpperCase();
  const strippedBankName = rawBankName.replace(/\b(LTD|LIMITED)\.?$/i, '').replace(/\s+/g, ' ').trim();

  if (rawBankId && banksById[rawBankId]) {
    data.bank_id = rawBankId;
  } else if (rawBankId && bankAliases[rawBankId]) {
    data.bank_id = bankAliases[rawBankId];
  } else if (rawBankName && bankAliases[rawBankName]) {
    data.bank_id = bankAliases[rawBankName];
  } else if (strippedBankName && bankAliases[strippedBankName]) {
    data.bank_id = bankAliases[strippedBankName];
  } else if (cleanIfsc.length >= 4 && ifscMap[cleanIfsc.slice(0, 4)]) {
    data.bank_id = ifscMap[cleanIfsc.slice(0, 4)];
  }

  // Resolve State ID & auto-sync Region radio ("1" = Delhi, "2" = Outside Delhi)
  const rawState = String(data.correspondence_address_ref_state_id || data.correspondence_address_state || '7').trim().toUpperCase();
  data.correspondence_address_ref_state_id = stateAliases[rawState] || rawState;
  data.region = String(data.correspondence_address_ref_state_id) === '7' ? '1' : (data.region ? String(data.region) : '2');

  // Normalize District alias
  if (data.correspondence_address_district) {
    const dKey = String(data.correspondence_address_district).trim().toUpperCase();
    data.correspondence_address_district = districtAliases[dKey] || dKey;
  }

  // Unlock page restrictions
  document.onkeydown = null;
  if ($) $('body, input, textarea, select').off('contextmenu copy cut paste');

  const form = document.getElementById('applicantForm');

  // Support Profile Edit form (https://eservices.dda.org.in/user/profile)
  if (!form) {
    const fillByLabelOrName = (selectors, labelKeywords, val) => {
      if (val === undefined || val === null || val === '') return false;
      for (const sel of selectors) {
        const el = document.querySelector(sel);
        if (el && !el.readOnly && !el.disabled) {
          el.value = String(val);
          el.dispatchEvent(new Event('input', { bubbles: true }));
          el.dispatchEvent(new Event('change', { bubbles: true }));
          return true;
        }
      }
      for (const lbl of document.querySelectorAll('label')) {
        const txt = lbl.textContent.trim().toUpperCase();
        if (labelKeywords.some(kw => txt.includes(kw))) {
          const group = lbl.closest('.form-group, .col-12, .col-md-6, .col-md-4, div');
          const inp = group ? group.querySelector('input:not([type="hidden"]):not([readonly]), textarea, select') : null;
          if (inp) {
            inp.value = String(val);
            inp.dispatchEvent(new Event('input', { bubbles: true }));
            inp.dispatchEvent(new Event('change', { bubbles: true }));
            return true;
          }
        }
      }
      return false;
    };

    let filledCount = 0;
    const fullName = [data.applicant_first_name, data.applicant_middle_name, data.applicant_last_name].filter(Boolean).join(' ');
    if (fillByLabelOrName(['input[name="name"]', '#name'], ['NAME'], fullName)) filledCount++;
    if (fillByLabelOrName(['input[name="dob"]', '#dob'], ['DATE OF BIRTH'], data.dob)) filledCount++;
    if (fillByLabelOrName(['input[name="residential_address"]', '#residential_address', 'textarea[name="residential_address"]'], ['RESIDENTIAL ADDRESS'], data.residential_address)) filledCount++;
    if (fillByLabelOrName(['input[name="residential_pin"]', '#residential_pin'], ['RESIDENTIAL PIN'], cleanDigits(data.residential_pin))) filledCount++;
    if (fillByLabelOrName(['#correspondence_address_house_no', 'input[name="correspondence_address_house_no"]', 'input[name="house_no"]'], ['CORRESPONDENCE HOUSE'], cleanAddress(data.correspondence_address_house_no))) filledCount++;
    if (fillByLabelOrName(['#correspondence_address_street', 'input[name="correspondence_address_street"]', 'input[name="street"]'], ['CORRESPONDENCE STREET'], cleanAddress(data.correspondence_address_street))) filledCount++;
    if (fillByLabelOrName(['#correspondence_address_area', 'input[name="correspondence_address_area"]', 'input[name="area"]'], ['CORRESPONDENCE AREA'], cleanAddress(data.correspondence_address_area))) filledCount++;
    if (fillByLabelOrName(['#correspondence_address_town', 'input[name="correspondence_address_town"]', 'input[name="town"]'], ['CORRESPONDENCE TOWN'], cleanAddress(data.correspondence_address_town))) filledCount++;
    if (fillByLabelOrName(['#correspondence_address_pin', 'input[name="correspondence_address_pin"]', 'input[name="pin"]'], ['CORRESPONDENCE PIN'], cleanDigits(data.correspondence_address_pin))) filledCount++;
    if (fillByLabelOrName(['#aadhar', 'input[name="aadhar"]'], ['AADHAR', 'AADHAAR'], cleanDigits(data.aadhar))) filledCount++;
    if (fillByLabelOrName(['input[name="depositer_name"]', '#depositer_name', 'input[name="depositor_name"]'], ['DEPOSITER NAME', 'DEPOSITOR NAME'], cleanAlphaSpaces(data.depositer_name || fullName))) filledCount++;
    if (data.gender) {
      const gRadio = document.querySelector(`input[type="radio"][name*="gender"][value="${data.gender}"]`);
      if (gRadio) {
        gRadio.checked = true;
        gRadio.dispatchEvent(new Event('change', { bubbles: true }));
        filledCount++;
      }
    }
    return filledCount > 0
      ? { ok: true, mode: 'profile_edit' }
      : { ok: false, error: 'DDA Application Form (#applicantForm) was not found on this page.' };
  }

  function attachFileToInput(inputSelector, fileObj) {
    if (!fileObj || !fileObj.base64) return false;
    const input = document.querySelector(inputSelector);
    if (!input) return false;

    const binary = atob(fileObj.base64);
    const bytes = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i++) {
      bytes[i] = binary.charCodeAt(i);
    }
    const file = new File([bytes], fileObj.fileName, {
      type: fileObj.mimeType,
      lastModified: Date.now()
    });
    const dt = new DataTransfer();
    dt.items.add(file);
    input.files = dt.files;

    input.dispatchEvent(new Event('change', { bubbles: true }));
    return true;
  }

  function setFieldValue(selector, val, forceReadonly = false) {
    if (val === undefined || val === null) return false;
    const el = document.querySelector(selector);
    if (!el) return false;
    if (el.readOnly && !forceReadonly && el.value && el.value.trim() !== '') {
      return true;
    }
    el.value = String(val);
    el.dispatchEvent(new Event('input', { bubbles: true }));
    el.dispatchEvent(new Event('change', { bubbles: true }));
    el.dispatchEvent(new Event('keyup', { bubbles: true }));
    el.dispatchEvent(new Event('blur', { bubbles: true }));
    return true;
  }

  const normalizeToken = s => String(s || '')
    .toUpperCase()
    .replace(/\b(DISTRICT|DELHI|NCT OF|LTD|LIMITED)\b/g, ' ')
    .replace(/[^A-Z0-9\s]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();

  function setSelectByValueOrText(selector, valOrText, triggerChange = true) {
    if (valOrText === undefined || valOrText === null || valOrText === '') return false;
    const sel = document.querySelector(selector);
    if (!sel) return false;

    const target = String(valOrText).trim().toUpperCase();
    const targetNorm = normalizeToken(target);
    let matchedValue = null;

    // 1. Exact option value match
    for (const opt of sel.options) {
      if (opt.value.trim().toUpperCase() === target) {
        matchedValue = opt.value;
        break;
      }
    }
    // 2. Exact option text match
    if (matchedValue === null) {
      for (const opt of sel.options) {
        if (!opt.value) continue;
        if (opt.text.trim().toUpperCase() === target) {
          matchedValue = opt.value;
          break;
        }
      }
    }
    // 3. Normalized core token match (prevents "NORTH" or "WEST" from matching "NORTH WEST")
    if (matchedValue === null && targetNorm) {
      for (const opt of sel.options) {
        if (!opt.value) continue;
        if (normalizeToken(opt.text) === targetNorm) {
          matchedValue = opt.value;
          break;
        }
      }
    }
    // 4. Whole-word boundary match fallback
    if (matchedValue === null && targetNorm) {
      const escaped = targetNorm.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
      const wordRegex = new RegExp(`^${escaped}\\b`, 'i');
      for (const opt of sel.options) {
        if (!opt.value) continue;
        if (wordRegex.test(normalizeToken(opt.text))) {
          matchedValue = opt.value;
          break;
        }
      }
    }

    if (matchedValue !== null) {
      const changed = sel.value !== matchedValue;
      sel.value = matchedValue;
      if (triggerChange) {
        // Dispatch a single native change event (invokes inline onchange & listeners without duplicate AJAX calls)
        sel.dispatchEvent(new Event('change', { bubbles: true }));
        if ($ && !sel.getAttribute('onchange') && changed) {$(sel).triggerHandler('change');
        }
      }
      return true;
    }
    return false;
  }

  function setRadio(name, val) {
    if (val === undefined || val === null || val === '') return false;
    const normVal = boolAliases[String(val).trim().toUpperCase()] ?? String(val).trim();
    const radio = document.querySelector(`input[type="radio"][name="${name}"][value="${normVal}"]`)
      || document.querySelector(`input[type="radio"][name="${name}"][value="${val}"]`);
    if (!radio) return false;
    if (!radio.checked) {
      radio.checked = true;
    }
    radio.dispatchEvent(new Event('click', { bubbles: true }));
    radio.dispatchEvent(new Event('change', { bubbles: true }));
    return true;
  }

  const forceReadonly = Boolean(data.overwrite_readonly_fields);

  // ==================== 1. PERSONAL DETAILS ====================
  if (data.applicant_first_name) setFieldValue('#applicant_first_name', cleanAlphaNoSpace(data.applicant_first_name), forceReadonly);
  if (data.applicant_middle_name !== undefined) setFieldValue('#applicant_middle_name', cleanAlphaNoSpace(data.applicant_middle_name), true);
  if (data.applicant_last_name !== undefined) setFieldValue('#applicant_last_name', cleanAlphaNoSpace(data.applicant_last_name), forceReadonly);

  if (data.gender) setRadio('gender', data.gender);
  setRadio('nationality', data.nationality || '1');

  if (data.father_name !== undefined) setFieldValue('#father_name', cleanAlphaSpaces(data.father_name), true);
  if (data.mother_name !== undefined) setFieldValue('#mother_name', cleanAlphaSpaces(data.mother_name), true);

  if (data.marital_status) {
    setSelectByValueOrText('#marital_status', data.marital_status);
    if (String(data.marital_status) === '2') {
      if ($) $('#marital_spouse').show();
      setFieldValue('#spouse_name', cleanAlphaSpaces(data.spouse_name), true);
    } else {
      setFieldValue('#spouse_name', '', true);
      if ($) $('#marital_spouse').hide();
    }
  }

  if (data.dob) setFieldValue('#dob', String(data.dob).trim(), forceReadonly);
  if (data.pan) setFieldValue('#pan', cleanAlnumNoSpace(data.pan), forceReadonly);
  if (data.aadhar) setFieldValue('#aadhar', cleanDigits(data.aadhar), true);

  if (data.ref_category_id) {
    setSelectByValueOrText('#ref_category_id', data.ref_category_id);
    const catEl = document.getElementById('ref_category_id');
    if (catEl && typeof window.ToggleCheckbox === 'function') {
      window.ToggleCheckbox(catEl.value);
    }
    const isPwdCategory = catEl && String(catEl.value) === '8';
    const isDisabledVal = isPwdCategory ? '1' : (data.is_physically_disabled ?? '0');
    setRadio('is_physically_disabled', isDisabledVal);
    if (isPwdCategory || String(isDisabledVal) === '1') {
      setRadio('percentage_of_physically_disabled', data.percentage_of_physically_disabled || '1');
    }
  }

  if (data.email_id !== undefined) setFieldValue('#email_id', String(data.email_id).trim(), forceReadonly);
  if (data.mobile) setFieldValue('#mobile', cleanDigits(data.mobile), forceReadonly);
  if (data.std_code !== undefined) setFieldValue('#std_code', cleanDigits(data.std_code), true);
  if (data.phone !== undefined) setFieldValue('#phone', cleanDigits(data.phone), true);

  if (filesMap.photograph) attachFileToInput('#image', filesMap.photograph);
  if (filesMap.signature) attachFileToInput('#signature', filesMap.signature);

  // ==================== 2. ELIGIBILITY DOCUMENTS (PARA 2.4) ====================
  const docs = data.documents || {};
  if (data.para_type !== undefined) {
    setSelectByValueOrText('#para_type', data.para_type);
    if (typeof window.toggleParaDocuments === 'function') {
      window.toggleParaDocuments(data.para_type);
    }

    if (data.para_type === '1a') {
      if (docs.emp_id_card_certificate_type) {
        setSelectByValueOrText('#emp_id_card_certificate_type', docs.emp_id_card_certificate_type);
        if (String(docs.emp_id_card_certificate_type) === '1' && filesMap.emp_id_card_1a) {
          attachFileToInput('#emp_id_card_1a', filesMap.emp_id_card_1a);
        } else if (String(docs.emp_id_card_certificate_type) === '2' && filesMap.emp_certificate_1a) {
          attachFileToInput('#emp_certificate_1a', filesMap.emp_certificate_1a);
        }
      }
      if (docs.salary_slip_form_16_type) {
        setSelectByValueOrText('#salary_slip_form_16_type', docs.salary_slip_form_16_type);
        if (String(docs.salary_slip_form_16_type) === '1' && filesMap.salary_slip) {
          attachFileToInput('#salary_slip', filesMap.salary_slip);
        } else if (String(docs.salary_slip_form_16_type) === '2' && filesMap.form_16) {
          attachFileToInput('#form_16', filesMap.form_16);
        }
      }
    } else if (data.para_type === '1b') {
      if (filesMap.professional_degree_certificate) {
        attachFileToInput('#professional_degree_certificate', filesMap.professional_degree_certificate);
      }
      if (filesMap.income_tax_return) {
        attachFileToInput('#income_tax_return', filesMap.income_tax_return);
      }
      if (docs.pro_reg_Certificate_issued) {
        setSelectByValueOrText('#pro_reg_Certificate_issued', docs.pro_reg_Certificate_issued);
        if (docs.pro_reg_Certificate_issued === 'other' && docs.other_pro_reg_Certificate_issued) {
          setFieldValue('#other_pro_reg_Certificate_issued', docs.other_pro_reg_Certificate_issued, true);
        }
        if (filesMap.pro_reg_Certificate_issued_doc) {
          attachFileToInput('#pro_reg_Certificate_issued_doc', filesMap.pro_reg_Certificate_issued_doc);
        }
      }
      if (docs.emp_id_card_certificate_1b) {
        setSelectByValueOrText('#emp_id_card_certificate_1b', docs.emp_id_card_certificate_1b);
        if (String(docs.emp_id_card_certificate_1b) === '1' && filesMap.emp_id_card_1b) {
          attachFileToInput('#emp_id_card_1b', filesMap.emp_id_card_1b);
        } else if (String(docs.emp_id_card_certificate_1b) === '2' && filesMap.emp_certificate_1b) {
          attachFileToInput('#emp_certificate_1b', filesMap.emp_certificate_1b);
        }
      }
    }
  }

  // ==================== 3. BANK DETAILS ====================
  if (data.bank_id || data.bank_name) {
    const matchedBank = setSelectByValueOrText('select[name="bank_id"]', data.bank_id);
    if (!matchedBank && data.bank_name) {
      setSelectByValueOrText('select[name="bank_id"]', data.bank_name);
    }
  }
  if (data.branch !== undefined) {
    setFieldValue('#branch', cleanAlphaSpaces(data.branch), true);
  }
  if (data.ifsc_code !== undefined) {
    setFieldValue('#ifsc_code', cleanIfsc, true);
  }
  if (data.bank_account_number !== undefined) {
    setFieldValue('#bank_account_number', cleanDigits(data.bank_account_number), true);
  }

  // ==================== 4. JOINT APPLICANT DETAILS ====================
  const isAddJoint = boolAliases[String(data.is_add_joint ?? '0').toUpperCase()] || '0';
  setRadio('is_add_joint', isAddJoint);
  if (isAddJoint !== '1') {
    if ($) $('.jointapp').hide();
  } else {
    if ($) $('.jointapp').show();
  }

  // ==================== 5. CORRESPONDENCE ADDRESS & AJAX DISTRICT ====================
  if (data.correspondence_address_house_no !== undefined) {
    setFieldValue('#correspondence_address_house_no', cleanAddress(data.correspondence_address_house_no), true);
  }
  if (data.correspondence_address_street !== undefined) {
    setFieldValue('#correspondence_address_street', cleanAddress(data.correspondence_address_street), true);
  }
  if (data.correspondence_address_area !== undefined) {
    setFieldValue('#correspondence_address_area', cleanAddress(data.correspondence_address_area), true);
  }
  if (data.correspondence_address_town !== undefined) {
    setFieldValue('#correspondence_address_town', cleanAddress(data.correspondence_address_town), true);
  }
  if (data.correspondence_address_pin !== undefined) {
    setFieldValue('#correspondence_address_pin', cleanDigits(data.correspondence_address_pin), true);
  }

  const targetState = data.correspondence_address_ref_state_id;
  const targetDistrictId = data.correspondence_address_ref_district_id;
  const targetDistrictText = data.correspondence_address_district;

  if (targetState) {
    const stateEl = document.getElementById('correspondence_address_ref_state_id');
    if (stateEl) {
      // Set state without firing duplicate change events, then invoke get_district exactly once
      setSelectByValueOrText('#correspondence_address_ref_state_id', targetState, false);
      if (typeof window.get_district === 'function') {
        window.get_district(stateEl);
      } else {
        stateEl.dispatchEvent(new Event('change', { bubbles: true }));
      }

      const applyDistrictAndRegion = () => {
        setRadio('region', data.region);
        const localityEl = document.getElementById('locality');
        if (!localityEl || localityEl.options.length <= 1) return false;
        let matched = false;
        if (targetDistrictId) {
          matched = setSelectByValueOrText('#locality', targetDistrictId);
        }
        if (!matched && targetDistrictText) {
          matched = setSelectByValueOrText('#locality', targetDistrictText);
        }
        return matched;
      };

      if (targetDistrictId || targetDistrictText) {
        const localityEl = document.getElementById('locality');
        if (localityEl) {
          // Observe DOM option mutations from AJAX response so late responses never wipe selection
          const observer = new MutationObserver(() => {
            if (applyDistrictAndRegion()) {
              observer.disconnect();
            }
          });
          observer.observe(localityEl, { childList: true });
          setTimeout(() => observer.disconnect(), 6000);
        }

        let attempts = 0;
        const maxAttempts = 50;
        const pollDistrict = () => {
          if (applyDistrictAndRegion()) return;
          attempts++;
          if (attempts < maxAttempts) {
            setTimeout(pollDistrict, 100);
          } else {
            const loc = document.getElementById('locality');
            if (loc) {
              const opt = document.createElement('option');
              opt.value = String(targetDistrictId || '96');
              opt.textContent = String(targetDistrictText || 'WEST DISTRICT');
              loc.appendChild(opt);
              setSelectByValueOrText('#locality', opt.value);
            }
          }
        };
        setTimeout(pollDistrict, 120);
      }
    }
  }

  setRadio('region', data.region);

  // ==================== 6. DECLARATION CHECKBOX ====================
  const ack = document.getElementById('acknowledge');
  if (ack) {
    ack.checked = data.acknowledge !== false;
    ack.dispatchEvent(new Event('change', { bubbles: true }));
  }

  // Clear stale jQuery Validate error messages on filled inputs
  if ($ && typeof $(form).valid === 'function') {
    $('label.error, span.error').hide();$('.error, .is-invalid').removeClass('error is-invalid');
  }

  return { ok: true };
}

async function runAutofill() {
  if (!activeTabId || !currentProfileData) return;
  fillBtn.disabled = true;
  fillBtn.textContent = 'Filling Form...';
  try {
    const refMem = await loadReferenceMemory();
    const results = await chrome.scripting.executeScript({
      target: { tabId: activeTabId },
      world: 'MAIN',
      func: fillDDAFormInMainWorld,
      args: [currentProfileData, currentLoadedFiles, refMem]
    });
    const res = results?.[0]?.result;
    if (res?.ok) {
      showStatus(`✓ Filled form from profiles/${currentProfileName}/data.json!`);
    } else {
      showStatus(res?.error || 'Could not fill form on this tab.', true);
    }
  } catch (err) {
    showStatus(`Error executing script on tab: ${err.message}`, true);
  } finally {
    fillBtn.disabled = false;
    fillBtn.textContent = `⚡ Fill DDA Form (${currentProfileName.toUpperCase()})`;
  }
}

async function initPopup() {
  const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
  if (tab) activeTabId = tab.id;

  const profiles = await loadProfilesList();
  const { rawText, detectedName, hasForm } = activeTabId
    ? await detectPageUser(activeTabId)
    : { rawText: '', detectedName: '', hasForm: false };

  if (detectedName) {
    detectedBanner.innerHTML = `Detected on page: <strong>${rawText || `Hi, ${detectedName}`}</strong> → folder <code>profiles/${detectedName}/</code>`;
    if (!profiles.includes(detectedName) && await checkProfileExists(detectedName)) {
      profiles.unshift(detectedName);
    }
  } else if (hasForm) {
    detectedBanner.textContent = 'DDA Application Form detected on active tab';
  } else {
    detectedBanner.textContent = 'Open the DDA Application Form tab to autofill';
  }

  profileSelect.innerHTML = '';
  for (const p of profiles) {
    const opt = document.createElement('option');
    opt.value = p;
    opt.textContent = p === detectedName ? `${p.toUpperCase()} (Auto-detected from page)` : p.toUpperCase();
    profileSelect.appendChild(opt);
  }

  const initialProfile = (detectedName && profiles.includes(detectedName)) ? detectedName : profiles[0];
  profileSelect.value = initialProfile;

  const loadedOk = await loadProfileFolder(initialProfile);
  if (loadedOk && hasForm && autoFillOnOpen.checked) {
    await runAutofill();
  }
}

profileSelect.addEventListener('change', async () => {
  statusBox.style.display = 'none';
  const ok = await loadProfileFolder(profileSelect.value);
  if (ok && autoFillOnOpen.checked) {
    await runAutofill();
  }
});

refreshBtn.addEventListener('click', async () => {
  statusBox.style.display = 'none';
  await loadProfileFolder(profileSelect.value);
});

addFolderBtn.addEventListener('click', async () => {
  const raw = customFolderInput.value.trim().toLowerCase();
  if (!raw) return;
  const stored = await chrome.storage.local.get(['customProfiles']);
  const customProfiles = Array.isArray(stored.customProfiles) ? stored.customProfiles : [];
  if (!customProfiles.includes(raw)) {
    customProfiles.push(raw);
    await chrome.storage.local.set({ customProfiles });
  }
  if (!Array.from(profileSelect.options).some(opt => opt.value === raw)) {
    const opt = document.createElement('option');
    opt.value = raw;
    opt.textContent = raw.toUpperCase();
    profileSelect.appendChild(opt);
  }
  profileSelect.value = raw;
  customFolderInput.value = '';
  await loadProfileFolder(raw);
});

autoFillOnOpen.addEventListener('change', async () => {
  await chrome.storage.local.set({ autoFillOnOpen: autoFillOnOpen.checked });
});

fillBtn.addEventListener('click', runAutofill);
document.addEventListener('DOMContentLoaded', initPopup);
