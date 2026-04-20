# studio and watchmen (resolved)

Previously both `studio.git` and `watchmen.git` resolved to the same GitHub repository. A **dedicated** `gilalmogy/studio` repository was created, and each local folder now maps to a **separate** remote.

| Local folder | Remote | Role |
|--------------|--------|------|
| `C:\apps\studio` | `https://github.com/gilalmogy/studio.git` | Studio app snapshot |
| `C:\apps\watchmen` | `https://github.com/gilalmogy/watchmen.git` | Watchmen app snapshot |

`git ls-remote` HEAD values are **different** for the two URLs.
