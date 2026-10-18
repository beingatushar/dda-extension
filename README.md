# DDA Form Profile Autofill Extension

Production-ready Chrome Extension (Manifest V3) for autofilling `https://eservices.dda.org.in/user/userApplicationfrom/*` and `https://eservices.dda.org.in/user/profile`.

## Key Features
- **Auto-Detection**: Reads the logged-in user banner (`Hi, <Name>`) and selects the matching `profiles/<name>/data.json` profile automatically.
- **Smart Reference & Toggle Resolution**:
  - Resolves `bank_id` via numeric ID, bank name alias, or 4-letter IFSC prefix (`UTIB` → `13`, `KKBK` → `15`, `SBIN` → `17`, `PSIB` → `86`, `SIBL` → `92`).
  - Handles asynchronous `#locality` (District) population using both `MutationObserver` and polling without firing duplicate `get_district()` AJAX calls.
  - Automatically syncs conditional fields (`marital_status` → `#spouse_name`, `ref_category_id` → PwD toggles, `state_id` → Delhi/Outside Delhi `region` radio, and Para 2.4 document uploads).
  - Sanitizes all inputs to match DDA's client-side jQuery Validate rules (`textonlynospace`, `textonly`, `textonlyaddress`, `alphanumericnospace`, `numbersonly`).

## Profiles Included (`profiles/`)
- `tushar` — Complete (Tushar Aggarwal — Kotak Bank `#15`, West District `#96`)
- `brijesh` — Complete (Brijesh Kumar Aggarwal — Axis Bank `#13`, West District `#96`)
- `sapna` — Complete (Sapna — South Indian Bank `#92`, West District `#96`)
- `meera` — Complete (Meera Devi — Punjab & Sind Bank `#86`, West District `#96`)
- `pankaj` — Complete (Pankaj — Axis Bank `#13`, North West District)
- `preeti` — Complete (Preeti Gupta — Axis Bank `#13`, North District)
- `sagari` — Complete (Sagari Devi — Axis Bank `#13`, West District `#96`)
- `tarun` — Complete (Tarun Kumar — Axis Bank `#13`, West District `#96`)
- `varun` — Nearly Complete (Varun Kumar Aggarwal — SBI `#17`, West District `#96`; needs `mobile` & `email_id`)
- `bhumika` — Scaffolded template (West District `#96`; needs personal and bank details)
