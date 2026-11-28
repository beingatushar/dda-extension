#!/usr/bin/env bash
set -euo pipefail

# Ensure git repo is initialized
if [ ! -d ".git" ]; then
  git init
  git add .
  git commit -m "chore: initial snapshot of DDA autofill extension"
fi

# ==============================================================================
# COMMIT 1: Enrich dda_reference_memory.json with complete aliases & IFSC map
# ==============================================================================
cat << 'EOF' > dda_reference_memory.json
{
  "_description": "Complete DDA Form Reference IDs & Field Mapping Memory (extracted directly from dda.html)",
  "hidden_scheme_fields": {
    "dda_scheme_id": "41",
    "scheme_id": "WeKYD"
  },
  "radio_and_checkbox_values": {
    "gender": {
      "M": "पुरुष Male",
      "F": "स्त्री Female",
      "T": "विपरीत लिंग Transgender"
    },
    "nationality": {
      "1": "भारतीय Indian (Mandatory - equalTo #nationality_1)",
      "2": "अन्य Other"
    },
    "is_physically_disabled": {
      "1": "हाँ Yes",
      "0": "नहीं No"
    },
    "percentage_of_physically_disabled": {
      "1": "40% से ऊपर Above 40% (Required for PwD Category 8)",
      "2": "40% से नीचे Below 40%"
    },
    "is_add_joint": {
      "1": "हाँ Yes (Add Joint Applicant)",
      "0": "नहीं No (No Joint Applicant)"
    },
    "region": {
      "1": "दिल्ली Delhi (Auto-selected when State ID is 7)",
      "2": "दिल्ली के बाहर Outside Delhi (Auto-selected when State ID != 7)"
    },
    "acknowledge": {
      "yes": "Checked (true)"
    }
  },
  "marital_status": {
    "1": "अविवाहित Single",
    "2": "विवाहित Married"
  },
  "applicant_categories_ref_category_id": {
    "8": "Persons with Disability(PwD)",
    "2": "General Category",
    "3": "Schedule Caste",
    "4": "Schedule Tribe",
    "7": "Ex-servicemen",
    "14": "Women"
  },
  "joint_applicant_categories_ref_category_id": {
    "15": "Auto/Cab Driver",
    "11": "Constuction Worker",
    "7": "Ex-servicemen",
    "17": "Freedom FIghter",
    "16": "Gallantry/ Arjuna Awardees",
    "2": "General Category",
    "9": "GOVT. EMPLOYEE",
    "18": "LAC",
    "8": "Persons with Disability(PwD)",
    "13": "PM SVANidhi registrant",
    "12": "PM Vishwakarma registrant",
    "10": "PwD GOVT. EMPLOYEE",
    "3": "Schedule Caste",
    "4": "Schedule Tribe",
    "1": "War Widow/Next of Kin",
    "14": "Women"
  },
  "joint_applicant_relations": {
    "1": "पिता Father",
    "2": "मां Mother",
    "3": "पति Husband",
    "4": "पत्नी Wife",
    "5": "पुत्र Son",
    "6": "पुत्री Daughter",
    "7": "भाई Brother",
    "8": "बहन Sister",
    "9": "दामाद Son in law",
    "10": "बहू Daughter in law",
    "11": "पोता Grand Son",
    "12": "पोती Grand Daughter",
    "13": "पोते की पत्नी Wife of Grand Son",
    "14": "पोती का पति Husband of Grand Daughter"
  },
  "eligibility_para_2_4": {
    "para_type": {
      "1a": "Individuals covered under Para 2.4(a)",
      "1b": "Individuals covered under Para 2.4(b)"
    },
    "para_1a_emp_id_card_certificate_type": {
      "1": "Employee's/Pensioner's Identity Card",
      "2": "Employer Certificate"
    },
    "para_1a_salary_slip_form_16_type": {
      "1": "Salary Slip",
      "2": "Form 16(TDS Certificate)"
    },
    "para_1b_pro_reg_Certificate_issued": {
      "NMC": "National Medical Commission (NMC)",
      "BCI": "Bar Council of India (BCI)",
      "ICAI": "Institute of Chartered Accountants of India (ICAI)",
      "ICSI": "Institute of Company Secretaries of India (ICSI)",
      "CMA": "Institute of Cost Accountants of India (ICAI/CMA)",
      "COA": "Council of Architecture (CoA)",
      "NCTE": "National Council for Teacher Education (NCTE)",
      "DCI": "Dental Council of India (DCI)",
      "INC": "Indian Nursing Council (INC)",
      "other": "Other"
    },
    "para_1b_emp_id_card_certificate_1b": {
      "1": "Employee Identity Card",
      "2": "Employer Certificate"
    }
  },
  "banks_bank_id": {
    "10": "ICICI Bank",
    "11": "Yes Bank",
    "12": "HDFC Bank",
    "13": "Axis Bank",
    "14": "IDBI Bank",
    "15": "Kotak Bank",
    "16": "CBI Bank",
    "17": "State Bank of India",
    "18": "Bank of Baroda",
    "19": "Bank of India",
    "20": "Punjab National Bank",
    "21": "Union Bank of India",
    "22": "SYNDICATE BANK",
    "23": "VIJAYA BANK",
    "24": "CORPORATION BANK",
    "25": "CANARA BANK",
    "26": "DENA BANK",
    "27": "ANDHRA BANK",
    "28": "STANDARD CHARTERED GRINDLAYS",
    "29": "INDIAN OVERSEAS BANK",
    "30": "BANK OF MAHARASHTRA",
    "31": "STATE BANK OF PATIALA",
    "32": "INDIAN BANK",
    "33": "ALLAHABAD BANK",
    "34": "ABN AMRO BANK",
    "35": "AMERICAN EXPRESS INC. BANKING",
    "36": "ANZ GRINDLAYS BANK",
    "37": "BANK OF AMERICA",
    "38": "BANK OF NOVA SCOTIA",
    "39": "BANK OF PUNJAB LTD.",
    "40": "BANK OF RAJASTHAN LTD.",
    "41": "BANK OF TOKYO-MITSUBHISHI LTD.",
    "42": "BANQUE NATIONAL DE-PARIS",
    "43": "BARCLAYS BANK PLC.",
    "44": "BENARAS STATE BANK LTD.",
    "45": "BHARAT OVERSEAS BANK LTD.",
    "46": "BOMBAY MERCANTILE CO-OP. BANK",
    "47": "CATHOLIC SYRIAN BANK LTD.",
    "48": "CENTURION BANK LTD.",
    "49": "CHINATRUST COMMERCIAL BANK",
    "50": "CITIBANK N.A.",
    "51": "CITIZEN CO-OP BANK LTD (NOIDA)",
    "52": "CITIZEN CO-OP BANK LTD (DELHI)",
    "53": "CITY UNION BANK LTD.",
    "54": "CREDIT AGRICOLE INDOSUEZ",
    "55": "CREDIT LYONNAIS",
    "56": "DELHI NAGARIK SAHAKARI BANK",
    "57": "DELHI STATE COOPERATIVE BANK",
    "58": "BANK OF MADURA LTD.",
    "59": "DEUTSCHE BANK",
    "60": "DEVELOPMENT CREDIT BANK LTD.",
    "61": "DHANLAKSHMI BANK LTD.",
    "62": "DREDNER BANK",
    "63": "FERDERAL BANK LTD.",
    "64": "GLOBAL TRUST BANK LTD.",
    "65": "GURGAON GRAMIN BANK, GURGAON",
    "66": "GHAZIABAD URBAN CO-OP BANK LTD",
    "67": "HSBC",
    "68": "H.P. STATE CO-OPERATIVE BANK",
    "69": "INDRAPRASTHA SAHKARI BANK LTD.",
    "70": "INDUSIND BANK LTD.",
    "71": "ING BANK",
    "72": "JAIN CO-OPERATIVE BANK LTD.",
    "73": "JAMIA CO-OPERATIVE BANK LTD.",
    "74": "JANTA CO-OPERATIVE BANK LTD.",
    "75": "JAMMU & KASHMIR BANK LTD.",
    "76": "KANGRA CO-OPERATIVE BANK LTD.",
    "77": "KARNATAKA BANK LTD.",
    "78": "KARUR VYSYA BANK LTD.",
    "79": "KHATTRI CO-OPERATIVE URBAN BAN",
    "80": "LAKSHMI VILAS BANK LTD.",
    "81": "LORD KRISHNA BANK LTD.",
    "82": "MASHREQ BANK PSC",
    "83": "NAINITAL BANK LTD.",
    "84": "NEDUNGADI BANK LTD.",
    "85": "ORIENTAL BANK OF COMMERCE",
    "86": "PUNJAB & SIND BANK",
    "87": "RAMGARHIA CO-OPERATIVE BANK LT",
    "88": "SAKURA BANK LTD.",
    "89": "SANGLI BANK LTD.",
    "90": "SANWA BANK LTD.",
    "91": "SOCIETE GENERAL",
    "92": "SOUTH INDIAN BANK LTD.",
    "93": "STANDARD CHARTERED BANK",
    "94": "STATE BANK OF BIKANER & JAIPUR",
    "95": "STATE BANK OF HYDERABAD",
    "96": "STATE BANK OF INDORE",
    "97": "STATE BANK OF MYSORE",
    "98": "STATE BANK OF SAURASHTRA",
    "99": "STATE BANK OF TRAVANCORE",
    "100": "TAMILNAD MERCANTILE BANK LTD.",
    "101": "TIMES BANK LTD.",
    "102": "UCO BANK",
    "103": "UNITED BANK OF INDIA",
    "104": "UNION WESTERN BANK LTD.",
    "105": "UTI BANK LTD.",
    "106": "VAISH CO-OPERATIVE ADARSH BANK",
    "107": "VAISH CO-OPERATIVE COMMERCIAL",
    "108": "VAISH CO-OP. NEW BANK LTD.",
    "109": "VYSYA BANK LTD.",
    "110": "HONGKONG & SHANGHAI BKG. CO",
    "111": "GENERAL POST OFFICE",
    "112": "POST OFFICE SAVING BANK",
    "113": "PUNJAB AND MAHARASTRA CO. BANK",
    "114": "AG BANK",
    "115": "BHAGAYODAY BANK",
    "116": "NAGRIC BANK",
    "117": "IDFC FIRST BANK",
    "118": "RATNAKAR BANK LTD",
    "135": "EQUITAS",
    "136": "BANDHAN",
    "137": "AU SMALL FINANCE",
    "138": "INDIAN BANK"
  },
  "ifsc_prefix_to_bank_id": {
    "ICIC": "10",
    "YESB": "11",
    "HDFC": "12",
    "UTIB": "13",
    "IBKL": "14",
    "KKBK": "15",
    "CBIN": "16",
    "SBIN": "17",
    "BARB": "18",
    "BKID": "19",
    "PUNB": "20",
    "UBIN": "21",
    "SYNB": "22",
    "VIJB": "23",
    "CORP": "24",
    "CNRB": "25",
    "BKDN": "26",
    "ANDB": "27",
    "IOBA": "29",
    "MAHB": "30",
    "STBP": "31",
    "IDIB": "32",
    "ALLA": "33",
    "CSBK": "47",
    "CITI": "50",
    "CIUB": "53",
    "DEUT": "59",
    "DCBL": "60",
    "DLXB": "61",
    "FDRL": "63",
    "HSBC": "67",
    "INDB": "70",
    "JAKA": "75",
    "KARB": "77",
    "KVBL": "78",
    "LAVB": "80",
    "NTBL": "83",
    "ORBC": "85",
    "PSIB": "86",
    "SIBL": "92",
    "SCBL": "93",
    "TMBL": "100",
    "UCBA": "102",
    "UTBI": "103",
    "IPOS": "112",
    "PMCB": "113",
    "IDFB": "117",
    "RATN": "118",
    "ESFB": "135",
    "BDBL": "136",
    "AUBL": "137"
  },
  "bank_aliases": {
    "SBI": "17",
    "STATE BANK OF INDIA": "17",
    "HDFC": "12",
    "HDFC BANK": "12",
    "HDFC BANK LTD": "12",
    "ICICI": "10",
    "ICICI BANK": "10",
    "ICICI BANK LTD": "10",
    "AXIS": "13",
    "AXIS BANK": "13",
    "AXIS BANK LTD": "13",
    "UTI BANK": "105",
    "KOTAK": "15",
    "KOTAK BANK": "15",
    "KOTAK MAHINDRA": "15",
    "KOTAK MAHINDRA BANK": "15",
    "KOTAK MAHINDRA BANK LTD": "15",
    "YES": "11",
    "YES BANK": "11",
    "YES BANK LTD": "11",
    "PNB": "20",
    "PUNJAB NATIONAL BANK": "20",
    "BOB": "18",
    "BANK OF BARODA": "18",
    "BOI": "19",
    "BANK OF INDIA": "19",
    "CANARA": "25",
    "CANARA BANK": "25",
    "UNION BANK": "21",
    "UNION BANK OF INDIA": "21",
    "IDBI": "14",
    "IDBI BANK": "14",
    "IDBI BANK LTD": "14",
    "CBI": "16",
    "CBI BANK": "16",
    "CENTRAL BANK": "16",
    "CENTRAL BANK OF INDIA": "16",
    "INDUSIND": "70",
    "INDUSIND BANK": "70",
    "INDUSIND BANK LTD": "70",
    "INDUSIND BANK LTD.": "70",
    "IDFC": "117",
    "IDFC FIRST": "117",
    "IDFC FIRST BANK": "117",
    "IDFC BANK": "117",
    "RBL": "118",
    "RBL BANK": "118",
    "RATNAKAR BANK": "118",
    "RATNAKAR BANK LTD": "118",
    "FEDERAL": "63",
    "FEDERAL BANK": "63",
    "FEDERAL BANK LTD": "63",
    "FERDERAL BANK LTD.": "63",
    "INDIAN BANK": "32",
    "INDIAN OVERSEAS BANK": "29",
    "IOB": "29",
    "UCO": "102",
    "UCO BANK": "102",
    "PUNJAB & SIND BANK": "86",
    "PUNJAB AND SIND BANK": "86",
    "PUNJAB & SIND": "86",
    "PSB": "86",
    "SOUTH INDIAN BANK": "92",
    "SOUTH INDIAN BANK LTD": "92",
    "SOUTH INDIAN BANK LTD.": "92",
    "SIB": "92",
    "BANK OF MAHARASHTRA": "30",
    "BOM": "30",
    "BANDHAN": "136",
    "BANDHAN BANK": "136",
    "AU SMALL FINANCE": "137",
    "AU SMALL FINANCE BANK": "137",
    "AU BANK": "137",
    "EQUITAS": "135",
    "EQUITAS SMALL FINANCE BANK": "135",
    "KARNATAKA BANK": "77",
    "KARNATAKA BANK LTD": "77",
    "KARUR VYSYA BANK": "78",
    "KARUR VYSYA BANK LTD": "78",
    "KVB": "78",
    "CITY UNION BANK": "53",
    "CITY UNION BANK LTD": "53",
    "CUB": "53",
    "TAMILNAD MERCANTILE BANK": "100",
    "TMB": "100",
    "NAINITAL BANK": "83",
    "NAINITAL BANK LTD": "83",
    "JAMMU & KASHMIR BANK": "75",
    "JAMMU AND KASHMIR BANK": "75",
    "J&K BANK": "75",
    "STANDARD CHARTERED": "93",
    "STANDARD CHARTERED BANK": "93",
    "CITIBANK": "50",
    "CITI BANK": "50",
    "HSBC BANK": "67",
    "DEUTSCHE BANK": "59",
    "POST OFFICE": "112",
    "POST OFFICE SAVING BANK": "112",
    "INDIA POST": "112"
  },
  "states_correspondence_address_ref_state_id": {
    "35": "Andaman And Nicobar Islands",
    "28": "Andhra Pradesh",
    "12": "Arunachal Pradesh",
    "18": "Assam",
    "10": "Bihar",
    "4": "Chandigarh",
    "22": "Chhattisgarh",
    "26": "Dadra And Nagar Haveli",
    "25": "Daman And Diu",
    "7": "Delhi",
    "30": "Goa",
    "24": "Gujarat",
    "6": "Haryana",
    "2": "Himachal Pradesh",
    "1": "Jammu And Kashmir",
    "20": "Jharkhand",
    "29": "Karnataka",
    "32": "Kerala",
    "37": "Ladakh",
    "31": "Lakshadweep",
    "23": "Madhya Pradesh",
    "27": "Maharashtra",
    "14": "Manipur",
    "17": "Meghalaya",
    "15": "Mizoram",
    "13": "Nagaland",
    "21": "Odisha",
    "34": "Puducherry",
    "3": "Punjab",
    "8": "Rajasthan",
    "11": "Sikkim",
    "33": "Tamil Nadu",
    "36": "Telangana",
    "16": "Tripura",
    "9": "Uttar Pradesh",
    "5": "Uttarakhand",
    "19": "West Bengal"
  },
  "state_aliases": {
    "DELHI": "7",
    "NEW DELHI": "7",
    "NCT OF DELHI": "7",
    "DL": "7",
    "HARYANA": "6",
    "HR": "6",
    "UTTAR PRADESH": "9",
    "UP": "9",
    "PUNJAB": "3",
    "PB": "3",
    "RAJASTHAN": "8",
    "RJ": "8",
    "UTTARAKHAND": "5",
    "UTTARANCHAL": "5",
    "UK": "5",
    "UA": "5",
    "HIMACHAL PRADESH": "2",
    "HP": "2",
    "CHANDIGARH": "4",
    "CH": "4",
    "JAMMU AND KASHMIR": "1",
    "JAMMU & KASHMIR": "1",
    "JK": "1",
    "LADAKH": "37",
    "LA": "37",
    "MAHARASHTRA": "27",
    "MH": "27",
    "KARNATAKA": "29",
    "KA": "29",
    "GUJARAT": "24",
    "GJ": "24",
    "MADHYA PRADESH": "23",
    "MP": "23",
    "BIHAR": "10",
    "BR": "10",
    "WEST BENGAL": "19",
    "WB": "19",
    "JHARKHAND": "20",
    "JH": "20",
    "ODISHA": "21",
    "ORISSA": "21",
    "OD": "21",
    "OR": "21",
    "CHHATTISGARH": "22",
    "CG": "22",
    "ASSAM": "18",
    "AS": "18",
    "ANDHRA PRADESH": "28",
    "AP": "28",
    "TELANGANA": "36",
    "TG": "36",
    "TS": "36",
    "TAMIL NADU": "33",
    "TN": "33",
    "KERALA": "32",
    "KL": "32",
    "GOA": "30",
    "GA": "30",
    "PUDUCHERRY": "34",
    "PONDICHERRY": "34",
    "PY": "34",
    "SIKKIM": "11",
    "SK": "11",
    "ARUNACHAL PRADESH": "12",
    "AR": "12",
    "NAGALAND": "13",
    "NL": "13",
    "MANIPUR": "14",
    "MN": "14",
    "MIZORAM": "15",
    "MZ": "15",
    "TRIPURA": "16",
    "TR": "16",
    "MEGHALAYA": "17",
    "ML": "17",
    "ANDAMAN AND NICOBAR ISLANDS": "35",
    "AN": "35",
    "DADRA AND NAGAR HAVELI": "26",
    "DN": "26",
    "DAMAN AND DIU": "25",
    "DD": "25",
    "LAKSHADWEEP": "31",
    "LD": "31"
  },
  "district_aliases": {
    "WEST": "WEST DISTRICT",
    "WEST DELHI": "WEST DISTRICT",
    "WEST DISTRICT": "WEST DISTRICT",
    "NORTH": "NORTH DISTRICT",
    "NORTH DELHI": "NORTH DISTRICT",
    "NORTH DISTRICT": "NORTH DISTRICT",
    "NORTH WEST": "NORTH WEST DISTRICT",
    "NORTH WEST DELHI": "NORTH WEST DISTRICT",
    "NORTH WEST DISTRICT": "NORTH WEST DISTRICT",
    "NORTH-WEST": "NORTH WEST DISTRICT",
    "NORTH EAST": "NORTH EAST DISTRICT",
    "NORTH EAST DELHI": "NORTH EAST DISTRICT",
    "NORTH EAST DISTRICT": "NORTH EAST DISTRICT",
    "NORTH-EAST": "NORTH EAST DISTRICT",
    "SOUTH": "SOUTH DISTRICT",
    "SOUTH DELHI": "SOUTH DISTRICT",
    "SOUTH DISTRICT": "SOUTH DISTRICT",
    "SOUTH WEST": "SOUTH WEST DISTRICT",
    "SOUTH WEST DELHI": "SOUTH WEST DISTRICT",
    "SOUTH WEST DISTRICT": "SOUTH WEST DISTRICT",
    "SOUTH-WEST": "SOUTH WEST DISTRICT",
    "SOUTH EAST": "SOUTH EAST DISTRICT",
    "SOUTH EAST DELHI": "SOUTH EAST DISTRICT",
    "SOUTH EAST DISTRICT": "SOUTH EAST DISTRICT",
    "SOUTH-EAST": "SOUTH EAST DISTRICT",
    "EAST": "EAST DISTRICT",
    "EAST DELHI": "EAST DISTRICT",
    "EAST DISTRICT": "EAST DISTRICT",
    "CENTRAL": "CENTRAL DISTRICT",
    "CENTRAL DELHI": "CENTRAL DISTRICT",
    "CENTRAL DISTRICT": "CENTRAL DISTRICT",
    "NEW DELHI": "NEW DELHI",
    "NEW DELHI DISTRICT": "NEW DELHI",
    "SHAHDARA": "SHAHDARA",
    "SHAHDARA DISTRICT": "SHAHDARA"
  },
  "category_aliases": {
    "GENERAL": "2",
    "GEN": "2",
    "UNRESERVED": "2",
    "UR": "2",
    "GENERAL CATEGORY": "2",
    "SC": "3",
    "SCHEDULE CASTE": "3",
    "SCHEDULED CASTE": "3",
    "ST": "4",
    "SCHEDULE TRIBE": "4",
    "SCHEDULED TRIBE": "4",
    "EX-SERVICEMEN": "7",
    "EX SERVICEMEN": "7",
    "ESM": "7",
    "PWD": "8",
    "PWBD": "8",
    "PERSONS WITH DISABILITY": "8",
    "PERSONS WITH DISABILITY(PWD)": "8",
    "WOMEN": "14",
    "WOMAN": "14",
    "WAR WIDOW": "1",
    "WAR WIDOW/NEXT OF KIN": "1",
    "GOVT EMPLOYEE": "9",
    "GOVT. EMPLOYEE": "9",
    "PWD GOVT. EMPLOYEE": "10",
    "CONSTRUCTION WORKER": "11",
    "CONSTUCTION WORKER": "11",
    "PM VISHWAKARMA": "12",
    "PM SVANIDHI": "13",
    "AUTO/CAB DRIVER": "15",
    "GALLANTRY": "16",
    "FREEDOM FIGHTER": "17",
    "LAC": "18"
  },
  "marital_aliases": {
    "SINGLE": "1",
    "UNMARRIED": "1",
    "1": "1",
    "MARRIED": "2",
    "2": "2"
  },
  "gender_aliases": {
    "M": "M",
    "MALE": "M",
    "F": "F",
    "FEMALE": "F",
    "T": "T",
    "TRANSGENDER": "T"
  },
  "boolean_radio_aliases": {
    "1": "1",
    "YES": "1",
    "Y": "1",
    "TRUE": "1",
    "0": "0",
    "NO": "0",
    "N": "0",
    "FALSE": "0"
  }
}
EOF

git add dda_reference_memory.json
git commit -m "fix(references): add IFSC prefix map and comprehensive bank, state, district, and category aliases"

# ==============================================================================
# COMMIT 2: Normalize all profiles/*/data.json in-place via Python
# ==============================================================================
python3 - << 'PYEOF'
import json
import glob
import os
import re

with open("dda_reference_memory.json", "r", encoding="utf-8") as f:
    ref = json.load(f)

banks_by_id = ref["banks_bank_id"]
bank_aliases = ref["bank_aliases"]
ifsc_map = ref["ifsc_prefix_to_bank_id"]
state_aliases = ref["state_aliases"]
states_by_id = ref["states_correspondence_address_ref_state_id"]
district_aliases = ref["district_aliases"]
category_aliases = ref["category_aliases"]
marital_aliases = ref["marital_aliases"]
gender_aliases = ref["gender_aliases"]
bool_aliases = ref["boolean_radio_aliases"]

def clean_text_only(val):
    if not val:
        return ""
    return re.sub(r"\s+", " ", re.sub(r"[^A-Z\s]", " ", str(val).upper())).strip()

def clean_address_part(val):
    if not val:
        return ""
    # Remove hyphens/forbidden symbols for correspondence fields
    return re.sub(r"\s+", " ", re.sub(r"[^A-Z0-9\s,./()&-]", " ", str(val).upper()).replace("-", " ")).strip()

for path in sorted(glob.glob("profiles/*/data.json")):
    with open(path, "r", encoding="utf-8") as f:
        data = json.load(f)

    # 1. Normalize gender, nationality, marital_status, category, disability
    g_raw = str(data.get("gender", "M")).strip().upper()
    data["gender"] = gender_aliases.get(g_raw, g_raw or "M")
    data["nationality"] = "1"

    m_raw = str(data.get("marital_status", "1")).strip().upper()
    data["marital_status"] = marital_aliases.get(m_raw, "1")
    if data["marital_status"] == "1":
        data["spouse_name"] = ""
    else:
        data["spouse_name"] = clean_text_only(data.get("spouse_name", ""))

    c_raw = str(data.get("ref_category_id", "2")).strip().upper()
    data["ref_category_id"] = category_aliases.get(c_raw, c_raw or "2")

    pwd_default = "1" if data["ref_category_id"] == "8" else "0"
    pwd_raw = str(data.get("is_physically_disabled", pwd_default)).strip().upper()
    data["is_physically_disabled"] = bool_aliases.get(pwd_raw, pwd_default)

    # 2. Resolve Bank ID & canonical Bank Name from IFSC / alias / ID
    ifsc = re.sub(r"\s+", "", str(data.get("ifsc_code", "")).upper())
    data["ifsc_code"] = ifsc
    b_id = str(data.get("bank_id", "")).strip().upper()
    b_name = str(data.get("bank_name", "")).strip().upper()

    resolved_bank_id = ""
    if b_id in banks_by_id:
        resolved_bank_id = b_id
    elif b_id in bank_aliases:
        resolved_bank_id = bank_aliases[b_id]
    elif b_name in bank_aliases:
        resolved_bank_id = bank_aliases[b_name]
    elif len(ifsc) >= 4 and ifsc[:4] in ifsc_map:
        resolved_bank_id = ifsc_map[ifsc[:4]]
    else:
        for k, v in banks_by_id.items():
            if v.upper() == b_name:
                resolved_bank_id = k
                break

    data["bank_id"] = resolved_bank_id
    if resolved_bank_id and resolved_bank_id in banks_by_id:
        data["bank_name"] = banks_by_id[resolved_bank_id]

    # Clean branch name (strip trailing 'BRANCH' if redundant on Uttam Nagar and strip non-alpha)
    branch_clean = clean_text_only(data.get("branch", ""))
    if branch_clean == "UTTAM NAGAR BRANCH":
        branch_clean = "UTTAM NAGAR"
    data["branch"] = branch_clean

    # 3. Clean & normalize State, District, Town, Region, and Correspondence Address
    data["correspondence_address_house_no"] = clean_address_part(data.get("correspondence_address_house_no", ""))
    data["correspondence_address_street"] = clean_address_part(data.get("correspondence_address_street", ""))
    data["correspondence_address_area"] = clean_address_part(data.get("correspondence_address_area", ""))

    s_raw = str(data.get("correspondence_address_ref_state_id") or data.get("correspondence_address_state") or "7").strip().upper()
    state_id = state_aliases.get(s_raw, s_raw if s_raw in states_by_id else "7")
    data["correspondence_address_ref_state_id"] = state_id
    data["correspondence_address_state"] = states_by_id.get(state_id, "Delhi")

    # Region must be "1" for Delhi (State ID 7) and "2" outside Delhi
    data["region"] = "1" if state_id == "7" else "2"

    # Normalize town for Delhi profiles
    if state_id == "7":
        data["correspondence_address_town"] = "DELHI"
    else:
        data["correspondence_address_town"] = clean_address_part(data.get("correspondence_address_town", ""))

    # Normalize District text & known District ID
    d_raw = str(data.get("correspondence_address_district", "")).strip().upper()
    norm_dist = district_aliases.get(d_raw, d_raw)
    data["correspondence_address_district"] = norm_dist

    if norm_dist == "WEST DISTRICT":
        data["correspondence_address_ref_district_id"] = "96"
    else:
        data.setdefault("correspondence_address_ref_district_id", "")

    # Ensure residential_address in sagari includes city & pin consistently
    if os.path.basename(os.path.dirname(path)) == "sagari":
        data["residential_address"] = "R-20, GURPREET NAGAR, UTTAM NAGAR, WEST DELHI - 110059"

    # Normalize joint applicant toggle
    j_raw = str(data.get("is_add_joint", "0")).strip().upper()
    data["is_add_joint"] = bool_aliases.get(j_raw, "0")
    data.setdefault("joint_applicants", [])
    data["acknowledge"] = bool(data.get("acknowledge", True))

    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")

print("Normalized all profile JSON files successfully.")
PYEOF

git add profiles/*/data.json
git commit -m "fix(profiles): resolve missing bank_id and district_id references and standardize address fields"

# ==============================================================================
# COMMIT 3: Enhance content.js to unlock paste/copy/contextmenu & expose helpers
# ==============================================================================
cat << 'EOF' > content.js
// content.js - Runs in MAIN world on DDA pages to unlock restricted inputs & shortcuts
(function () {
  function unlockPageRestrictions() {
    try {
      document.onkeydown = null;
      document.oncontextmenu = null;
      document.oncopy = null;
      document.oncut = null;
      document.onpaste = null;

      const $ = window.jQuery || window.$;
      if ($) {
        $('body, input, textarea, select').off('contextmenu copy cut paste drop');
      }

      const fields = document.querySelectorAll('input, textarea');
      for (const el of fields) {
        el.onpaste = null;
        el.oncopy = null;
        el.oncut = null;
        el.ondrop = null;
        if (el.getAttribute('onpaste')) el.removeAttribute('onpaste');
        if (el.getAttribute('oncopy')) el.removeAttribute('oncopy');
        if (el.getAttribute('oncut')) el.removeAttribute('oncut');
      }
    } catch (_) {
      // Ignore errors on non-form pages
    }
  }

  unlockPageRestrictions();
  document.addEventListener('DOMContentLoaded', unlockPageRestrictions);
})();
EOF

git add content.js
git commit -m "refactor(content): unlock inline copy/paste/contextmenu restrictions across all DDA form inputs"

# ==============================================================================
# COMMIT 4: Refactor popup.js to eliminate AJAX race conditions & redundancy
# ==============================================================================
cat << 'EOF' > popup.js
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
EOF

git add popup.js
git commit -m "refactor(autofill): fix district AJAX race condition, add IFSC bank resolution, and sanitize inputs"

# ==============================================================================
# COMMIT 5: Bump manifest.json version & update README.md profile documentation
# ==============================================================================
python3 - << 'PYEOF'
import json

with open("manifest.json", "r", encoding="utf-8") as f:
    manifest = json.load(f)

manifest["version"] = "1.2.0"

with open("manifest.json", "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2, ensure_ascii=False)
    f.write("\n")
PYEOF

cat << 'EOF' > README.md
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
EOF

git add manifest.json README.md
git commit -m "docs(readme): update profile completion statuses and bump extension version to 1.2.0"

echo ""
echo "All upgrades applied! Recent git commit log:"
git log -n 6 --oneline