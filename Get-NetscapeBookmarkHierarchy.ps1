<#

.SYNOPSIS

    Parses a Netscape Bookmarks HTML file and extracts folder hierarchy and bookmark details.

.DESCRIPTION

    This function reads a browser bookmarks export file (Netscape format) and parses both
    the folder structure and individual bookmarks. It uses a stack-based algorithm to track
    folder nesting and builds complete folder paths for each bookmark.
    
    The function returns two collections:
    - FolderHierarchy: Contains all folders with their depth, parent relationships, timestamps, and bookmark counts
    - BookmarkHierarchy: Contains all bookmarks with their URLs, creation dates, and folder locations

.PARAMETER Path

    The full path to the Netscape Bookmarks HTML file.
    - Must exist and be a file (leaf path).
    - Must have a .html extension.
    - File will be read using UTF-8 encoding.

.PARAMETER OutputType

    Specifies the format of the returned data.
    Accepted values:
    - PSObject  : Returns hashtable with arrays of [pscustomobject] (default).
    - HashTable : Returns hashtable with arrays of [ordered] hashtables.
    - Json      : Returns a JSON string representation of both hierarchies.

.PARAMETER DisplayResults

    Optional switch parameter. When specified, displays formatted output showing:
    - Folder hierarchy table with bookmark counts
    - Nested folder tree view with bookmark counts
    - Bookmarks table with folder paths
    - Bookmarks grouped by folder

.OUTPUTS

    Varies based on OutputType:
    - PSObject  : Hashtable containing FolderHierarchy and BookmarkHierarchy as arrays of [pscustomobject]
    - HashTable : Hashtable containing FolderHierarchy and BookmarkHierarchy as arrays of [ordered] hashtables
    - Json      : [string] containing JSON representation of both hierarchies

    FolderHierarchy properties:
        Name, Line, Depth, ParentFolder, Created, LastModified, Bookmarks_Count
    
    BookmarkHierarchy properties:
        Bookmark_Label, Bookmark_Url, Bookmark_Created, Folder_Path, 
        Folder_Label, Folder_Created, Folder_Last_Modified, Depth, Line

.EXAMPLE

    PS> $result = Get-NetscapeBookmarkHierarchy -Path 'C:\Exports\bookmarks.html'
    PS> $result.FolderHierarchy | Where-Object { $_.Bookmarks_Count -gt 10 }
    
    Parses bookmarks and retrieves folders containing more than 10 bookmarks.

.EXAMPLE

    PS> Get-NetscapeBookmarkHierarchy -Path "$env:USERPROFILE\Desktop\bookmarks.html" -DisplayResults
    
    Parses bookmarks and displays formatted output to console with bookmark counts.

.EXAMPLE

    PS> $result = Get-NetscapeBookmarkHierarchy -Path '.\bookmarks.html' -OutputType HashTable
    PS> $result.BookmarkHierarchy | Export-Csv -Path 'bookmarks.csv' -NoTypeInformation
    
    Parses bookmarks as hashtables and exports them to CSV file.

.EXAMPLE

    PS> $json = Get-NetscapeBookmarkHierarchy -Path '.\bookmarks.html' -OutputType Json
    PS> $json | Out-File 'bookmarks.json' -Encoding UTF8
    
    Exports bookmarks and folders to JSON format.

.EXAMPLE

    PS> $result = Get-NetscapeBookmarkHierarchy -Path '.\bookmarks.html'
    PS> $result.FolderHierarchy | Where-Object { $_.Name -eq "Scripting" }
    
    Retrieves all folders named "Scripting" with their bookmark counts.

.NOTES

    Author: Jdxe88
    Version: 2.0
    
    - The function expects standard Netscape bookmark format (exported from Chrome, Firefox, Edge)
    - Folder timestamps are extracted from ADD_DATE and LAST_MODIFIED attributes
    - Bookmark timestamps are extracted from ADD_DATE attributes
    - Times are converted from Unix epoch seconds to local DateTime
    - Root-level bookmarks (no parent folder) are assigned to "Other Favourites"
    - The stack-based parser correctly handles deeply nested folder structures
    - Bookmarks_Count includes only direct children, not bookmarks in subfolders

.LINK

    https://docs.microsoft.com/en-us/powershell/

#>

function Get-NetscapeBookmarkHierarchy {

    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            HelpMessage = "Enter the full path to the Netscape bookmarks HTML file.")]
        [ValidateScript({
            if (-not (Test-Path $_ -PathType Leaf)) {
                throw "The file '$_' does not exist or is not a file."
            }
            if ([System.IO.Path]::GetExtension($_) -ne '.html') {
                throw "The file must have a .html extension."
            }
            $true
        })]
        [string]$Path,

        [Parameter(
            Mandatory = $false,
            HelpMessage = "Select the output format for returned data.")]
        [ValidateSet("PSObject", "HashTable", "Json")]
        [string]$OutputType = "PSObject",

        [Parameter(Mandatory = $false)]
        [switch]$DisplayResults
    )

    begin {
        Write-Verbose "Loading bookmark file: $Path"
        $bookmarkContent = Get-Content -LiteralPath $Path -Encoding UTF8
        Write-Verbose "File loaded successfully. Total lines: $($bookmarkContent.Count)"
    }

    process {

        # Index all lines containing HTML tags
        $bookmarkindex = $bookmarkContent | Select-String -SimpleMatch '<' -List
        Write-Verbose "Found $($bookmarkindex.Count) lines with HTML tags"

        # Classify each line by type
        foreach ($cIndex in $bookmarkindex) {
            if ($cIndex.Line -like "*<DL>*") {
                $cIndex | Add-Member -MemberType NoteProperty -Name "Type" -Value "Open_Container" -Force
            }
            if ($cIndex.Line -like "*<DT><H3*") {
                $cIndex | Add-Member -MemberType NoteProperty -Name "Type" -Value "Folder" -Force
            }
            if ($cIndex.Line -like "*<DT><A HREF*") {
                $cIndex | Add-Member -MemberType NoteProperty -Name "Type" -Value "Bookmark" -Force
            }
            if ($cIndex.Line -like "*</DL>*") {
                $cIndex | Add-Member -MemberType NoteProperty -Name "Type" -Value "Close_Container" -Force
            }
        }

        # Create a stack-based parser to track folder hierarchy
        $stack = [System.Collections.Generic.Stack[object]]::new()
        $folderHierarchy = @()
        $bookmarkHierarchy = @()

        Write-Verbose "Parsing bookmark hierarchy..."

        foreach ($item in $bookmarkindex) {
            switch ($item.Type) {

                "Folder" {
                    if ($item.Line -match '<H3[^>]*>([^<]+)') {
                        $folderName = $matches[1]
                    } else {
                        $folderName = "Unknown"
                    }

                    $folderCreated = $null
                    $folderModified = $null

                    if ($item.Line -match 'ADD_DATE="(\d+)"') {
                        $folderCreated = [System.DateTimeOffset]::FromUnixTimeSeconds($matches[1]).LocalDateTime
                    }

                    if ($item.Line -match 'LAST_MODIFIED="(\d+)"') {
                        $folderModified = [System.DateTimeOffset]::FromUnixTimeSeconds($matches[1]).LocalDateTime
                    }

                    $folderObj = [PSCustomObject]@{
                        Name = $folderName
                        Line = $item.LineNumber
                        Depth = $stack.Count
                        ParentFolder = if ($stack.Count -gt 0) { $stack.Peek().Name } else { $null }
                        Created = $folderCreated
                        LastModified = $folderModified
                        Bookmarks_Count = 0
                    }

                    $folderHierarchy += $folderObj
                }

                "Open_Container" {
                    if ($folderHierarchy.Count -gt 0) {
                        $lastFolder = $folderHierarchy[-1]
                        if ($lastFolder.Line -eq ($item.LineNumber - 1) -or 
                            $lastFolder.Line -eq ($item.LineNumber - 2)) {
                            $stack.Push($lastFolder)
                        }
                    }
                }

                "Bookmark" {
                    $url = $null
                    if ($item.Line -match 'HREF="([^"]+)"') {
                        $url = $matches[1]
                    }

                    $label = $null
                    if ($item.Line -match '>([^<]+)</A>') {
                        $label = $matches[1]
                    }

                    $bookmarkCreated = $null
                    if ($item.Line -match 'ADD_DATE="(\d+)"') {
                        $bookmarkCreated = [System.DateTimeOffset]::FromUnixTimeSeconds($matches[1]).LocalDateTime
                    }

                    $folderPath = if ($stack.Count -gt 0) {
                        ($stack.ToArray()[($stack.Count-1)..0] | Select-Object -ExpandProperty Name) -join ' > '
                    } else {
                        "(Root)"
                    }

                    $parentFolder = if ($stack.Count -gt 0) { $stack.Peek() } else { $null }

                    if (-not $parentFolder.Name) {
                        $parentFolderName = "Other Favourites"
                    } else {
                        $parentFolderName = $parentFolder.Name
                        $parentFolder.Bookmarks_Count++
                    }

                    $bookmarkObj = [PSCustomObject]@{
                        Bookmark_Label       = $label
                        Bookmark_Url         = $url
                        Bookmark_Created     = $bookmarkCreated
                        Folder_Path          = $folderPath
                        Folder_Label         = $parentFolderName
                        Folder_Created       = $parentFolder.Created
                        Folder_Last_Modified = $parentFolder.LastModified
                        Depth                = $stack.Count
                        Line                 = $item.LineNumber
                    }

                    $bookmarkHierarchy += $bookmarkObj
                }

                "Close_Container" {
                    if ($stack.Count -gt 0) {
                        $stack.Pop() | Out-Null
                    }
                }
            }
        }

        Write-Verbose "Parsing complete. Found $($folderHierarchy.Count) folders and $($bookmarkHierarchy.Count) bookmarks"

        if ($DisplayResults) {
            Write-Host "`n=== FOLDER HIERARCHY ===" -ForegroundColor Cyan
            $folderHierarchy | Format-Table Name, Depth, ParentFolder, Bookmarks_Count, Created, Line -AutoSize

            Write-Host "`n=== NESTED FOLDERS ===" -ForegroundColor Cyan
            $folderHierarchy | Where-Object { $null -ne $_.ParentFolder } | ForEach-Object {
                Write-Host ("  " * $_.Depth) "└─ $($_.Name) ($($_.Bookmarks_Count) bookmarks) (inside $($_.ParentFolder))"
            }

            Write-Host "`n=== BOOKMARKS ===" -ForegroundColor Green
            $bookmarkHierarchy | Format-Table Bookmark_Label, Folder_Path, Bookmark_Url, Depth -AutoSize

            Write-Host "`n=== BOOKMARKS BY FOLDER ===" -ForegroundColor Yellow
            $bookmarkHierarchy | Group-Object Folder_Path | ForEach-Object {
                Write-Host "`n$($_.Name) ($($_.Count) bookmarks)"
            }
        }

        switch ($OutputType) {
            "PSObject" { 
                return @{
                    FolderHierarchy   = $folderHierarchy
                    BookmarkHierarchy = $bookmarkHierarchy
                }
            }
            "HashTable" {
                return @{
                    FolderHierarchy   = $folderHierarchy | ForEach-Object { $_ | Select-Object * -AsHashTable }
                    BookmarkHierarchy = $bookmarkHierarchy | ForEach-Object { $_ | Select-Object * -AsHashTable }
                }
            }
            "Json" {
                return @{
                    FolderHierarchy   = $folderHierarchy
                    BookmarkHierarchy = $bookmarkHierarchy
                } | ConvertTo-Json -Depth 10
            }
        }
    }
}
