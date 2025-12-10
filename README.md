# Get-NetscapeBookmarkHierarchy

A PowerShell function for parsing Netscape-format bookmark exports (Chrome, Firefox, Edge) and generating a detailed hierarchy of folders and bookmarks.  
Supports multiple output formats and optional on-screen visualization.

---

## 📌 Overview

`Get-NetscapeBookmarkHierarchy` reads a Netscape-style *bookmarks.html* file and constructs:

### **📁 FolderHierarchy**
Includes:
- Folder name  
- Depth level  
- Parent folder  
- Created & modified timestamps  
- The count of **direct** bookmarks inside each folder  
- Line number where the folder was found

### **🔖 BookmarkHierarchy**
Includes:
- Bookmark label  
- Bookmark URL  
- Created timestamp  
- Folder path (full hierarchy)  
- Immediate parent folder  
- Line number and depth

A stack-based parser ensures accurate tracking of deeply nested folder structures.

---

## 🚀 Features

- Parses Chrome / Edge / Firefox **Netscape bookmark exports**
- Extracts:
  - Folder structure  
  - Bookmark metadata  
  - Parent/child relationships  
- Computes full folder paths (e.g., `Programming > PowerShell > Modules`)
- Supports multiple output types:
  - **PSObject** (default)
  - **HashTable**
  - **JSON**
- Optional formatted console output (folder tables, tree view, bookmark lists)
- Converts Unix timestamps to local DateTime
- Automatically assigns root-level bookmarks to **"Other Favourites"**

---

## 📥 Parameters

### **`-Path`** (Required)
Path to the Netscape bookmark HTML file.  
Validations:
- Must exist  
- Must be a *file*  
- Must have a `.html` extension  

### **`-OutputType`**
Specifies output format:

| Value      | Returns |
|------------|---------|
| `PSObject` | Hashtable containing arrays of `[pscustomobject]` |
| `HashTable` | Hashtable containing arrays of ordered hashtables |
| `Json`     | JSON string |

Default: **PSObject**

### **`-DisplayResults`**
Switch to enable formatted console output:
- Folder hierarchy table  
- Nested tree view  
- Bookmark table  
- Bookmarks grouped by folder  

---

## 📤 Outputs

### **FolderHierarchy fields**
- `Name`
- `Line`
- `Depth`
- `ParentFolder`
- `Created`
- `LastModified`
- `Bookmarks_Count`

### **BookmarkHierarchy fields**
- `Bookmark_Label`
- `Bookmark_Url`
- `Bookmark_Created`
- `Folder_Path`
- `Folder_Label`
- `Folder_Created`
- `Folder_Last_Modified`
- `Depth`
- `Line`

---

## 📚 Examples

### **Parse bookmarks with default output**
```powershell
$result = Get-NetscapeBookmarkHierarchy -Path 'C:\Exports\bookmarks.html'
$result.FolderHierarchy | Where-Object { $_.Bookmarks_Count -gt 10 }
```

### **Parse and show formatted results**
```powershell
Get-NetscapeBookmarkHierarchy -Path "$env:USERPROFILE\Desktop\bookmarks.html" -DisplayResults
```

### **Export bookmark data to CSV**
```powershell
$result = Get-NetscapeBookmarkHierarchy -Path '.\bookmarks.html' -OutputType HashTable'
$result.BookmarkHierarchy | Export-Csv -Path 'bookmarks.csv' -NoTypeInformation
```

### **Export data to JSON**
```powershell
$json = Get-NetscapeBookmarkHierarchy -Path '.\bookmarks.html' -OutputType Json
$json | Out-File 'bookmarks.json' -Encoding UTF8
```

### **Find a folder by name**
```powershell
$result = Get-NetscapeBookmarkHierarchy -Path '.\bookmarks.html'
$result.FolderHierarchy | Where-Object { $_.Name -eq "Scripting" }
```

---

## 📝 Notes

- Designed for standard Netscape-format bookmark exports.
- Correctly parses deeply nested folder structures using a stack-based method.
- Converts Unix epoch timestamps to local DateTime.
- Folder `Bookmarks_Count` includes only **direct** bookmarks, not subfolders.
- Root-level bookmarks assigned to **"Other Favourites"**.
- Author: **Jdxe88**

---

## 🔗 Documentation
PowerShell Docs:  
https://docs.microsoft.com/en-us/powershell/
