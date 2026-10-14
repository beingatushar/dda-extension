# DDA Application Form Profile Autofill Extension

A custom, undetectable Chrome Extension (Manifest V3) built specifically for `https://eservices.dda.org.in/user/userApplicationfrom/*`.

## Key Features
- **Auto-Detects Logged-in Profile**: Reads `Hi, Tushar` from the top-right `#profile` element on the DDA page and automatically selects `profiles/tushar/`.
- **Dropdown Profile Selector**: Switch between `tushar` or any other profile folder listed in `profiles/profiles.json` (or add new folders directly from the popup UI).
- **100% Complete Form Filling + File Uploads**:
  - Fills **Personal Details**, **Eligibility Documents (Para 2.4 `1a` & `1b`)**, **Bank Details**, **Joint Applicant Details** (up to 3 joint applicants), **Correspondence Address**, and checks the **Declaration** box.
  - Programmatically attaches your local PDF/JPG/PNG files from `profiles/<name>/` directly into `<input type="file">` fields using `DataTransfer` and triggers DDA's `validateDocWithImages()` and `previewFileLink()` functions so the **"View Uploaded Document"** preview links appear immediately.
  - Triggers DDA's AJAX District call (`get_district`) after selecting your State and automatically selects your District (`#locality`) once the dropdown options load.
  - Removes DDA's `Ctrl+V`, `F12`, `Ctrl+Shift+I`, and right-click blocks in the page's `MAIN` execution world.

## Installation Instructions
1. Extract `dda_autofill_extension.zip` to a folder on your computer.
2. Place your actual documents (`< 100 KB` PDF/JPG/PNG files) inside `profiles/tushar/` and edit `profiles/tushar/data.json` with your exact details.
3. Open Chrome/Edge/Brave and navigate to `chrome://extensions/`.
4. Enable **Developer mode** (toggle in the top-right corner).
5. Click **Load unpacked** and select the extracted `dda-autofill-extension` folder.
6. Open `https://eservices.dda.org.in/user/userApplicationfrom/*` and click the **DDA** extension icon in your toolbar!

## Adding More Profiles
1. Create a new folder under `profiles/`, for example `profiles/amit/`.
2. Copy `profiles/tushar/data.json` into `profiles/amit/data.json` and put Amit's PDFs/images inside `profiles/amit/`.
3. Add `"amit"` to `profiles/profiles.json` (or type `amit` into the **Add folder name** box inside the extension popup).
