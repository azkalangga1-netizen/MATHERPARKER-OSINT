# MATHERPAKER OSINT

**MATHERPAKER OSINT** is a lightweight, menu-driven Bash utility for Termux and Linux. It brings together selected public-information checks and third-party command-line tools in one terminal interface.

> Use this project only for accounts, domains, and systems that you own or are explicitly authorized to assess. The tool is not intended to identify private individuals, discover private accounts, or track someone's home or real-time location.

## Purpose

The project was created to make a few common, passive OSINT and domain-audit tasks easier to access from a single terminal menu. It provides a simple interface for launching username-search engines, checking public DNS information, reviewing basic web response details, and saving reports locally.

MATHERPAKER OSINT is an interface and helper script. It does not own or maintain the databases used by Maigret or Sherlock.

## Features

| Menu | Feature | Description |
|---|---|---|
| 01 | Maigret username scan | Checks public profile pages using Maigret's site database. |
| 02 | Maigret all-sites scan | Runs Maigret with its all-sites option. |
| 03 | Sherlock username scan | Checks public username/profile URL patterns using Sherlock. |
| 04 | Email format and DNS check | Checks email syntax and public DNS records for its domain. It does not verify mailbox ownership or inbox access. |
| 05 | Full domain audit | Collects selected public DNS, WHOIS, HTTP header, TLS certificate, `robots.txt`, and `security.txt` information. |
| 06 | Google Maps link builder | Creates a Google Maps search link from a place name or address already known to the operator. |
| 07 | RDAP lookup | Retrieves publicly available domain registration data through RDAP. |
| 08 | Passive subdomain hints | Retrieves hostname names found in public Certificate Transparency records. A listed hostname is not proof that a host is online. |
| 09 | HTTP headers check | Displays response headers for a specified website. |
| 10 | Quick domain report | Saves a compact DNS, HTTPS, and RDAP report. |
| 11 | Saved reports | Lists or opens the local report directory when a compatible opener is available. |
| 12 | Install/update engines | Installs or updates Maigret and Sherlock with Python pip. |
| 13 | Dependency diagnostics | Shows whether common commands are available. |
| 14–15 | Help and About | Displays usage guidance and project information. |

## Requirements

- Bash
- Python 3 and pip
- `curl`
- Recommended system utilities: `dnsutils` (`dig`), `whois`, and `openssl`
- Optional: `termux-open-url` on Termux or `xdg-open` on desktop Linux
- Maigret and Sherlock for username scans

Some menu items may be unavailable until their dependencies are installed.

## Installation

### Termux (Android)

```bash
pkg update && pkg upgrade -y
pkg install bash python curl dnsutils whois openssl -y
```

Clone the repository:

```bash
git clone https://github.com/YOUR_USERNAME/MATHERPAKER-OSINT.git
cd MATHERPAKER-OSINT
```

Make the script executable and run it:

```bash
chmod +x matherpaker_osint.sh
./matherpaker_osint.sh
```

### Linux

Install Bash, Python 3, pip, curl, DNS utilities, WHOIS, and OpenSSL using your distribution's package manager. Then clone and run the project using the commands above.

## Installing the username engines

From the main menu, choose **12 — Install/update engines**, or run:

```bash
python3 -m pip install --user --upgrade maigret sherlock-project
```

If the commands `maigret` or `sherlock` are not found after installation, check that Python's user executable directory is included in your `PATH`, then restart the terminal.

## Usage

1. Start the script.
2. Select a numbered menu item.
3. Enter the username, email, domain, or known public place requested by that feature.
4. Read the results in the terminal.
5. Find generated reports in the `reports/` directory.

The Google Maps builder includes options to open the generated link, search for another place, or return to the main menu.

## Reports

Reports are stored locally in the `reports/` directory by default. You can override the location with the `MATHERPAKER_REPORT_DIR` environment variable:

```bash
MATHERPAKER_REPORT_DIR="$HOME/matherpaker-reports" ./matherpaker_osint.sh
```

Do not commit reports containing personal, confidential, or otherwise sensitive information to a public repository.

## Important limitations

- A username match is only a lead. It does **not** prove that two accounts belong to the same person.
- Websites may change their page structure, block automated requests, rate-limit traffic, or return false positives.
- Email syntax and DNS checks do not confirm that a mailbox exists or that you own it.
- RDAP, WHOIS, DNS, and Certificate Transparency data may be incomplete, delayed, or privacy-redacted.
- Certificate Transparency names are passive observations, not confirmation of active subdomains.
- A Google Maps link is generated from the place text supplied by the operator. The tool does not locate a person or infer a private residence.
- Results depend on third-party services, network access, installed dependencies, and their current availability.

## Responsible use

You are responsible for complying with applicable laws, platform terms, and privacy requirements. Only assess accounts and domains you own or have explicit permission to test. Do not use this project for harassment, doxxing, stalking, credential theft, unauthorized access, or attempts to identify or locate private individuals.

## Credits and references

MATHERPAKER OSINT uses or can launch these independently maintained projects:

- [Maigret](https://github.com/soxoj/maigret) — username search across public websites.
- [Sherlock](https://github.com/sherlock-project/sherlock) — username search across social networks and websites.

Other public services used by selected features include DNS resolvers, RDAP, Certificate Transparency (`crt.sh`), HTTP servers, and Google Maps. Their availability and policies are outside this project's control.

## Project structure

```text
MATHERPAKER-OSINT/
├── matherpaker_osint.sh
├── README.md
├── requirements.txt
├── .gitignore
└── docs/
    └── USAGE.md
```

## License

No license has been selected for this repository yet. Until a license is added, do not assume that others have permission to redistribute or modify this project. Check the licenses of all third-party dependencies separately.
