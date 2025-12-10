# Get-NetscapeBookmarkHierarchy

A PowerShell function for parsing browser bookmark export files (Netscape bookmark format) and generating a complete, structured hierarchy of folders and bookmarks.  
Supports Chrome, Firefox, Edge, and other browsers that use the standard Netscape bookmark export format.

---

## ✨ Features

- Parses **folder hierarchy** and **bookmark entries**
- Extracts **timestamps** (ADD_DATE & LAST_MODIFIED)
- Handles **deeply nested folders** using a stack-based algorithm
- Builds full folder paths for each bookmark
- Returns results as:
  - **PSObject** (default)
  - **Hashtables**
  - **JSON string**
- Optional **DisplayResults** switch outputs:
  - Folder summary table
  - Folder tree view
  - Bookmark table
  - Bookmarks grouped by folder

---

## 📦 Function Overview

This function reads a `.html` Netscape-style browser bookmarks file and parses:

### **FolderHierarchy**
Includes:
- Name  
- Line  
- Depth  
- ParentFolder  
- Created  
- LastModified  
- Bookmarks_Count (direct children only)

### **BookmarkHierarchy**
Includes:
- Bookmark_Label  
- Bookmark_Url  
- Bookmark_Created  
- Folder_Path  
- Folder_Label  
- Folder_Created  
- Folder_Last_Modified  
- Depth  
- Line  

---

## 📥 Parameters

| Parameter | Description |
|----------|-------------|
| **Path** | Full path to the exported bookmarks HTML file. Must exist and end in `.html`. |
| **OutputType** | Output format: `PSObject` (default), `HashTable`, or `Json`. |
| **DisplayResults** | When used, prints formatted tables and tree output to console. |

---

## 🚀 Examples

### **Parse bookmarks and return objects**
```powershell
$result = Get-NetscapeBookmarkHierarchy -Path 'C:\Exports\bookmarks.html'
$result.FolderHierarchy | Where-Object { $_.Bookmarks_Count -gt 10 }
```

### **Display formatted results**
```powershell
Get-NetscapeBookmarkHierarchy -Path "$env:USERPROFILE\Desktop\bookmarks.html" -DisplayResults
```

### **Export parsed data to CSV**
```powershell
$result = Get-NetscapeBookmarkHierarchy -Path '.\bookmarks.html' -OutputType HashTable
$result.BookmarkHierarchy | Export-Csv -Path 'bookmarks.csv' -NoTypeInformation
```

### **Export to JSON**
```powershell
$json = Get-NetscapeBookmarkHierarchy -Path '.\bookmarks.html' -OutputType Json
$json | Out-File 'bookmarks.json' -Encoding UTF8
```

### **Find specific folders**
```powershell
$result = Get-NetscapeBookmarkHierarchy -Path '.\bookmarks.html'
$result.FolderHierarchy | Where-Object { $_.Name -eq "Scripting" }
```

---

## 🧠 Notes

- Compatible with bookmarks exported from **Chrome**, **Firefox**, **Edge**, and others.
- Unix epoch timestamps are automatically converted to **local DateTime**.
- Root-level bookmarks with no parent folder are assigned to **"Other Favourites"**.
- The parser uses a **stack-based system** to correctly interpret nested `<DL>` blocks.

---

## 👤 Author

**Jdxe88**  
Version **2.0**

---

## 📚 Additional Resources

Microsoft PowerShell Documentation:  
https://docs.microsoft.com/en-us/powershell/

---

## 📜 License
