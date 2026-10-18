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

let currentProfileName = '';
let currentProfileData = null;
let currentLoadedFiles = {};
let referenceMemory = null;
let activeTabId = null;

function showStatus(msg, isError = false) {
  statusBox.style.display = 'block';
  statusBox.className = 'status-box ' + (isError ? 'status-error' : 'status-success');
  statusBox.textContent = msg;
}

function getMimeType(filename) {
  const ext = filename.split('.').pop().toLowerCase();
  if (ext === 'pdf') return 'application/pdf';
  if (ext === 'png') return 'image/png';
  if (ext === 'jpg' || ext === 'jpeg') return 'image/jpeg';
  return 'application/octet-stream';
}

function arrayBufferToBase64(buffer) {
  let binary = '';
  const bytes = new Uint8Array(buffer);
  const len = bytes.byteLength;
  for (let i = 0; i < len; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary);
}

async function checkProfileExists(folderName) {
  try {
    const url = chrome.runtime.getURL(`profiles/${folderName}/data.json`);
    const res = await fetch(url, { cache: 'no-store' });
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
  let profiles = ['tushar', 'preeti', 'pankaj', 'meera', 'tarun'];
  try {
    const res = await fetch(chrome.runtime.getURL('profiles/profiles.json'), { cache: 'no-store' });
    if (res.ok) {
      const list = await res.json();
      if (Array.isArray(list) && list.length > 0) {
        profiles = list.map(p => String(p).trim().toLowerCase());
      }
    }
  } catch (e) {
    console.warn('Could not read profiles/profiles.json, using default list:', e);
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
    if (results && results[0] && results[0].result) {
      const { rawText, hasForm, firstNameVal } = results[0].result;
      let detectedName = '';
      if (rawText) {
        const match = rawText.match(/Hi\s*,\s*([A-Za-z0-9_-]+)/i);
        if (match && match[1]) {
          detectedName = match[1].trim().toLowerCase();
        } else {
          detectedName = rawText.replace(/^Hi\s*,?\s*/i, '').trim().split(/\s+/)[0].toLowerCase();
        }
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

async function loadProfileFolder(folderName) {
  currentProfileName = folderName;
  currentProfileData = null;
  currentLoadedFiles = {};
  profileDetailsList.innerHTML = '';
  filesList.innerHTML = '';

  try {
    const dataUrl = chrome.runtime.getURL(`profiles/${folderName}/data.json`);
    const res = await fetch(dataUrl, { cache: 'no-store' });
    if (!res.ok) {
      throw new Error(`profiles/${folderName}/data.json not found`);
    }
    const data = await res.json();
    currentProfileData = data;

    const fullName = [data.applicant_first_name, data.applicant_middle_name, data.applicant_last_name]
      .filter(Boolean).join(' ') || folderName.toUpperCase();
    const catMap = {
      "2": "General", "3": "SC", "4": "ST", "7": "Ex-Servicemen", "8": "PwD", "14": "Women"
    };
    const isComplete = Boolean(data.father_name && data.bank_account_number && data.ifsc_code && data.correspondence_address_pin);

    profileDetailsList.innerHTML = `
      <div><strong>Name:</strong> ${fullName}</div>
      <div><strong>Father:</strong> ${data.father_name || '<span style="color:#b91c1c">Missing</span>'}</div>
      <div><strong>Category:</strong> ${catMap[String(data.ref_category_id)] || data.ref_category_id || '-'}</div>
      <div><strong>Bank:</strong> ${data.bank_name || data.bank_id || '<span style="color:#b91c1c">Missing</span>'}</div>
      <div><strong>Bank A/c:</strong> ${data.bank_account_number || '<span style="color:#b91c1c">Missing</span>'}</div>
      <div><strong>IFSC:</strong> ${data.ifsc_code || '<span style="color:#b91c1c">Missing</span>'}</div>
      <div><strong>District:</strong> ${data.correspondence_address_district || '<span style="color:#b91c1c">Missing</span>'}</div>
      <div><strong>Pincode:</strong> ${data.correspondence_address_pin || '<span style="color:#b91c1c">Missing</span>'}</div>
    `;

    const fileMappings = [];
    const docs = data.documents || {};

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
          <span class="${isTooLarge ? 'file-missing' : 'file-ok'}">${isTooLarge ? '⚠ >100KB (' + sizeKB + 'KB)' : '✓ ' + sizeKB + ' KB'}</span>`;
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
    profileStatusBadge.className = 'badge ' + (badgeReady ? 'badge-ok' : 'badge-error');
    fillBtn.textContent = `⚡ Fill DDA Form (${folderName.toUpperCase()})`;
    fillBtn.disabled = false;
    return true;
  } catch (err) {
    profileStatusBadge.textContent = 'Missing JSON';
    profileStatusBadge.className = 'badge badge-error';
    profileDetailsList.innerHTML = `<div style="grid-column: 1 / -1; color:#b91c1c;">Could not load <code>profiles/${folderName}/data.json</code>.</div>`;
    fillBtn.disabled = true;
    return false;
  }
}

// Function injected directly into the DDA page's MAIN world
function fillDDAFormInMainWorld(data, filesMap, refMemory) {
  refMemory = refMemory || {};
  const bankAliases = refMemory.bank_aliases || {};
  const stateAliases = refMemory.state_aliases || {};
  const categoryAliases = refMemory.category_aliases || {};
  const maritalAliases = refMemory.marital_aliases || {};

  // Normalize aliases using dda_reference_memory.json
  if (data.marital_status) {
    const mKey = String(data.marital_status).trim().toUpperCase();
    if (maritalAliases[mKey]) data.marital_status = maritalAliases[mKey];
  }
  if (data.ref_category_id) {
    const cKey = String(data.ref_category_id).trim().toUpperCase();
    if (categoryAliases[cKey]) data.ref_category_id = categoryAliases[cKey];
  }
  if (data.bank_id || data.bank_name) {
    const bKey = String(data.bank_id || data.bank_name).trim().toUpperCase();
    if (bankAliases[bKey]) data.bank_id = bankAliases[bKey];
  }
  if (data.correspondence_address_ref_state_id || data.correspondence_address_state) {
    const sKey = String(data.correspondence_address_ref_state_id || data.correspondence_address_state).trim().toUpperCase();
    if (stateAliases[sKey]) data.correspondence_address_ref_state_id = stateAliases[sKey];
  }

  // Unlock right-click and keyboard shortcuts (Ctrl+V, F12, etc.)
  document.onkeydown = null;
  const $ = window.jQuery || window.$;
  if ($) {
    $('body').off('contextmenu');
  }

  const form = document.getElementById('applicantForm');

  // Support Profile Edit form (https://eservices.dda.org.in/user/profile) if #applicantForm is not on this page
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
      const labels = Array.from(document.querySelectorAll('label'));
      for (const lbl of labels) {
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
    if (fillByLabelOrName(['input[name="residential_pin"]', '#residential_pin'], ['RESIDENTIAL PIN'], data.residential_pin)) filledCount++;
    if (fillByLabelOrName(['#correspondence_address_house_no', 'input[name="correspondence_address_house_no"]', 'input[name="house_no"]'], ['CORRESPONDENCE HOUSE'], data.correspondence_address_house_no)) filledCount++;
    if (fillByLabelOrName(['#correspondence_address_street', 'input[name="correspondence_address_street"]', 'input[name="street"]'], ['CORRESPONDENCE STREET'], data.correspondence_address_street)) filledCount++;
    if (fillByLabelOrName(['#correspondence_address_area', 'input[name="correspondence_address_area"]', 'input[name="area"]'], ['CORRESPONDENCE AREA'], data.correspondence_address_area)) filledCount++;
    if (fillByLabelOrName(['#correspondence_address_town', 'input[name="correspondence_address_town"]', 'input[name="town"]'], ['CORRESPONDENCE TOWN'], data.correspondence_address_town)) filledCount++;
    if (fillByLabelOrName(['#correspondence_address_pin', 'input[name="correspondence_address_pin"]', 'input[name="pin"]'], ['CORRESPONDENCE PIN'], data.correspondence_address_pin)) filledCount++;
    if (fillByLabelOrName(['#aadhar', 'input[name="aadhar"]'], ['AADHAR', 'AADHAAR'], data.aadhar)) filledCount++;
    if (fillByLabelOrName(['input[name="depositer_name"]', '#depositer_name', 'input[name="depositor_name"]'], ['DEPOSITER NAME', 'DEPOSITOR NAME'], data.depositer_name || fullName)) filledCount++;
    if (data.gender) {
      const gRadio = document.querySelector(`input[type="radio"][name*="gender"][value="${data.gender.toUpperCase()}"]`);
      if (gRadio) { gRadio.checked = true; gRadio.dispatchEvent(new Event('change', { bubbles: true })); filledCount++; }
    }
    if (filledCount > 0) {
      return { ok: true, mode: 'profile_edit' };
    }
    return { ok: false, error: 'DDA Application Form (#applicantForm) was not found on this page.' };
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
    if ($) $(input).trigger('change');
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
    if ($) $(el).trigger('change').trigger('keyup');
    return true;
  }

  function setSelectByValueOrText(selector, valOrText) {
    if (valOrText === undefined || valOrText === null || valOrText === '') return false;
    const sel = document.querySelector(selector);
    if (!sel) return false;
    const target = String(valOrText).trim().toUpperCase();
    const targetCore = target.replace(/\s+(DISTRICT|DELHI)$/i, '').trim();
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
        if (opt.text.trim().toUpperCase() === target) {
          matchedValue = opt.value;
          break;
        }
      }
    }
    // 3. Exact core name match after stripping trailing "DISTRICT" or "DELHI" (prevents "NORTH" from matching "NORTH WEST DISTRICT")
    if (matchedValue === null) {
      for (const opt of sel.options) {
        if (!opt.value) continue;
        const optCore = opt.text.trim().toUpperCase().replace(/\s+(DISTRICT|DELHI)$/i, '').trim();
        if (optCore === targetCore) {
          matchedValue = opt.value;
          break;
        }
      }
    }
    // 4. Substring fallback
    if (matchedValue === null) {
      for (const opt of sel.options) {
        if (!opt.value) continue;
        if (opt.text.trim().toUpperCase().includes(target)) {
          matchedValue = opt.value;
          break;
        }
      }
    }

    if (matchedValue !== null) {
      sel.value = matchedValue;
      sel.dispatchEvent(new Event('change', { bubbles: true }));
      if ($) $(sel).trigger('change');
      return true;
    }
    return false;
  }

  function setRadio(name, val) {
    if (val === undefined || val === null || val === '') return false;
    const radio = document.querySelector(`input[type="radio"][name="${name}"][value="${val}"]`);
    if (!radio) return false;
    radio.checked = true;
    radio.dispatchEvent(new Event('click', { bubbles: true }));
    radio.dispatchEvent(new Event('change', { bubbles: true }));
    if ($) $(radio).trigger('click').trigger('change');
    return true;
  }

  const forceReadonly = Boolean(data.overwrite_readonly_fields);

  // ==================== 1. PERSONAL DETAILS ====================
  if (data.applicant_first_name) setFieldValue('#applicant_first_name', data.applicant_first_name.toUpperCase(), forceReadonly);
  if (data.applicant_middle_name !== undefined) setFieldValue('#applicant_middle_name', data.applicant_middle_name.toUpperCase(), true);
  if (data.applicant_last_name !== undefined) setFieldValue('#applicant_last_name', data.applicant_last_name.toUpperCase(), forceReadonly);

  if (data.gender) setRadio('gender', data.gender.toUpperCase());
  setRadio('nationality', data.nationality || '1');

  if (data.father_name !== undefined) setFieldValue('#father_name', data.father_name.toUpperCase(), true);
  if (data.mother_name !== undefined) setFieldValue('#mother_name', data.mother_name.toUpperCase(), true);

  if (data.marital_status) {
    setSelectByValueOrText('#marital_status', data.marital_status);
    if (String(data.marital_status) === '2' || String(data.marital_status).toUpperCase() === 'MARRIED') {
      if ($) $('#marital_spouse').show();
      setFieldValue('#spouse_name', (data.spouse_name || '').toUpperCase(), true);
    }
  }

  if (data.dob) setFieldValue('#dob', data.dob, forceReadonly);
  if (data.pan) setFieldValue('#pan', data.pan.toUpperCase(), forceReadonly);
  if (data.aadhar) setFieldValue('#aadhar', String(data.aadhar).replace(/\D+/g, ''), true);

  if (data.ref_category_id) {
    setSelectByValueOrText('#ref_category_id', data.ref_category_id);
    const catEl = document.getElementById('ref_category_id');
    if (catEl && typeof window.ToggleCheckbox === 'function') {
      window.ToggleCheckbox(catEl.value);
    }
    if (catEl && String(catEl.value) === '8') {
      setRadio('is_physically_disabled', data.is_physically_disabled || '1');
      setRadio('percentage_of_physically_disabled', data.percentage_of_physically_disabled || '1');
    }
  }

  if (data.email_id) setFieldValue('#email_id', data.email_id, forceReadonly);
  if (data.mobile) setFieldValue('#mobile', String(data.mobile).replace(/\D+/g, ''), forceReadonly);
  if (data.std_code !== undefined) setFieldValue('#std_code', data.std_code, true);
  if (data.phone !== undefined) setFieldValue('#phone', data.phone, true);

  if (filesMap.photograph) attachFileToInput('#image', filesMap.photograph);
  if (filesMap.signature) attachFileToInput('#signature', filesMap.signature);

  // ==================== 2. ELIGIBILITY DOCUMENTS (PARA 2.4) ====================
  const docs = data.documents || {};
  if (data.para_type) {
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
    // Strip hyphens/punctuation so DDA's .textonly validation rule never rejects the branch name
    const cleanBranch = String(data.branch).toUpperCase().replace(/[^A-Z\s]/g, ' ').replace(/\s+/g, ' ').trim();
    setFieldValue('#branch', cleanBranch, true);
  }
  if (data.ifsc_code !== undefined) {
    setFieldValue('#ifsc_code', String(data.ifsc_code).toUpperCase().replace(/\s+/g, ''), true);
  }
  if (data.bank_account_number !== undefined) {
    setFieldValue('#bank_account_number', String(data.bank_account_number).replace(/\D+/g, ''), true);
  }

  // ==================== 4. JOINT APPLICANT DETAILS ====================
  const isAddJoint = String(data.is_add_joint || '0');
  setRadio('is_add_joint', isAddJoint);
  if (isAddJoint !== '1') {
    if ($) $('.jointapp').hide();
  }

  // ==================== 5. CORRESPONDENCE ADDRESS & AJAX DISTRICT ====================
  if (data.correspondence_address_house_no !== undefined) {
    setFieldValue('#correspondence_address_house_no', data.correspondence_address_house_no.toUpperCase(), true);
  }
  if (data.correspondence_address_street !== undefined) {
    setFieldValue('#correspondence_address_street', data.correspondence_address_street.toUpperCase(), true);
  }
  if (data.correspondence_address_area !== undefined) {
    setFieldValue('#correspondence_address_area', data.correspondence_address_area.toUpperCase(), true);
  }
  if (data.correspondence_address_town !== undefined) {
    setFieldValue('#correspondence_address_town', data.correspondence_address_town.toUpperCase(), true);
  }
  if (data.correspondence_address_pin !== undefined) {
    setFieldValue('#correspondence_address_pin', String(data.correspondence_address_pin).replace(/\D+/g, ''), true);
  }

  const targetState = data.correspondence_address_ref_state_id || data.correspondence_address_state;
  const targetDistrictId = data.correspondence_address_ref_district_id;
  const targetDistrictText = data.correspondence_address_district;

  if (targetState) {
    const stateEl = document.getElementById('correspondence_address_ref_state_id');
    if (stateEl) {
      setSelectByValueOrText('#correspondence_address_ref_state_id', targetState);
      if (typeof window.get_district === 'function') {
        window.get_district(stateEl);
      }

      if (targetDistrictId || targetDistrictText) {
        let attempts = 0;
        const maxAttempts = 50;
        const selectDistrictWhenReady = () => {
          const localityEl = document.getElementById('locality');
          if (!localityEl) return;
          if (localityEl.options.length > 1) {
            let matched = false;
            if (targetDistrictId) {
              matched = setSelectByValueOrText('#locality', targetDistrictId);
            }
            if (!matched && targetDistrictText) {
              matched = setSelectByValueOrText('#locality', targetDistrictText);
            }
            return;
          }
          attempts++;
          if (attempts < maxAttempts) {
            setTimeout(selectDistrictWhenReady, 100);
          } else {
            const opt = document.createElement('option');
            opt.value = String(targetDistrictId || '96');
            opt.textContent = String(targetDistrictText || 'WEST DISTRICT');
            localityEl.appendChild(opt);
            setSelectByValueOrText('#locality', opt.value);
          }
        };
        setTimeout(selectDistrictWhenReady, 150);
      }
    }
  }

  if (data.region) {
    setRadio('region', String(data.region));
  }

  // ==================== 6. DECLARATION CHECKBOX ====================
  const ack = document.getElementById('acknowledge');
  if (ack) {
    ack.checked = data.acknowledge !== false;
    ack.dispatchEvent(new Event('change', { bubbles: true }));
    if ($) $(ack).trigger('change');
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
    const res = results && results[0] ? results[0].result : null;
    if (res && res.ok) {
      showStatus(`✓ Filled form from profiles/${currentProfileName}/data.json!`);
    } else {
      showStatus(res && res.error ? res.error : 'Could not fill form on this tab.', true);
    }
  } catch (err) {
    showStatus('Error executing script on tab: ' + err.message, true);
  } finally {
    fillBtn.disabled = false;
    fillBtn.textContent = `⚡ Fill DDA Form (${currentProfileName.toUpperCase()})`;
  }
}

async function initPopup() {
  const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
  if (tab) activeTabId = tab.id;

  const profiles = await loadProfilesList();
  const { rawText, detectedName, hasForm } = activeTabId ? await detectPageUser(activeTabId) : { rawText: '', detectedName: '', hasForm: false };

  if (detectedName) {
    detectedBanner.innerHTML = `Detected on page: <strong>${rawText || ('Hi, ' + detectedName)}</strong> → folder <code>profiles/${detectedName}/</code>`;
    if (!profiles.includes(detectedName)) {
      const exists = await checkProfileExists(detectedName);
      if (exists) {
        profiles.unshift(detectedName);
      }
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
  let existsInDropdown = false;
  for (const opt of profileSelect.options) {
    if (opt.value === raw) existsInDropdown = true;
  }
  if (!existsInDropdown) {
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
