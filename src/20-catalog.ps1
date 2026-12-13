# ===========================================================================
#  KATALOG PRODUK
#  Satu tempat untuk mengatur semua yang perlu diblokir.
#
#  Menambah aplikasi lain:
#    1. tambahkan satu blok @{ ... } di bawah
#    2. tambahkan target di config.json
#    3. jalankan: pwsh -File build.ps1
#
#  Field:
#    Id              dipakai untuk nama grup firewall + nama log (huruf kecil)
#    Title           nama yang tampil di layar
#    Source          keterangan server lisensi (kosmetik)
#    Roots           folder induk yang berisi folder aplikasi
#    FolderPatterns  pola nama folder di dalam Roots (boleh wildcard)
#    AllFolders      $true  = blokir semua folder yang cocok
#                    $false = hanya versi terbaru
#    ExtraFolders    folder tambahan (mis. folder licensing di Common Files)
#    ExcludeKeywords kata kunci nama exe yang tidak boleh diblokir
#    Domains         domain untuk file hosts (daftar awal, silakan sesuaikan)
#    Directions      arah rule firewall
#    Note            catatan tambahan yang ditampilkan sebelum proses
# ===========================================================================

$AcCatalog = @{
    sap2000 = @{
        Id              = 'sap2000'
        Title           = 'CSI SAP2000'
        Source          = 'CSi license server (csiamerica.com)'
        Roots           = (Get-AcVendorRoots -Vendor 'Computers and Structures')
        FolderPatterns  = @('SAP2000 *', 'SAP2000')
        AllFolders      = $false
        ExtraFolders    = @()
        ExcludeKeywords = @()
        Domains         = @(
            'license.csiamerica.com'
            'licensing.computersandstructures.com'
            'activation.csiamerica.com'
        )
        Directions      = @('Outbound', 'Inbound')
        Note            = 'Hanya versi terbaru yang diblokir.'
    }

    etabs = @{
        Id              = 'etabs'
        Title           = 'CSI ETABS'
        Source          = 'CSi license server (csiamerica.com)'
        Roots           = (Get-AcVendorRoots -Vendor 'Computers and Structures')
        FolderPatterns  = @('ETABS *', 'ETABS')
        AllFolders      = $false
        ExtraFolders    = @()
        ExcludeKeywords = @()
        Domains         = @(
            'license.csiamerica.com'
            'licensing.computersandstructures.com'
            'activation.csiamerica.com'
        )
        Directions      = @('Outbound', 'Inbound')
        Note            = 'Hanya versi terbaru yang diblokir.'
    }

    corel = @{
        Id              = 'corel'
        Title           = 'CorelDRAW Graphics Suite'
        Source          = 'Corel activation server (corel.com)'
        Roots           = (Get-AcVendorRoots -Vendor 'Corel')
        FolderPatterns  = @('Corel*')
        AllFolders      = $true
        ExtraFolders    = @()
        ExcludeKeywords = @()
        Domains         = @(
            'apps.corel.com'
            'origin-mc.corel.com'
            'iws.corel.com'
        )
        Directions      = @('Outbound', 'Inbound')
        Note            = 'Jalankan ini sebelum aktivasi CorelDRAW.'
    }

    adobe = @{
        Id              = 'adobe'
        Title           = 'Adobe Creative Cloud'
        Source          = 'Adobe licensing server (adobe.com)'
        Roots           = (Get-AcVendorRoots -Vendor 'Adobe')
        FolderPatterns  = @('Adobe *')
        AllFolders      = $true
        ExtraFolders    = @(Get-AcCommonRoots -Vendor 'Adobe\AdobeGCClient')
        ExcludeKeywords = @()
        Domains         = @(
            'activate.adobe.com'
            'practivate.adobe.com'
            'ereg.adobe.com'
            'activate.wip.adobe.com'
            'activate-sea.adobe.com'
            'activate-sjc0.adobe.com'
            'wwis-dubc1-vip60.adobe.com'
            'wip.adobe.com'
            'wip1.adobe.com'
            'wip2.adobe.com'
            'wip3.adobe.com'
            'wip4.adobe.com'
            '3dns.adobe.com'
            '3dns-1.adobe.com'
            '3dns-2.adobe.com'
            '3dns-3.adobe.com'
            '3dns-4.adobe.com'
            'adobe-dns.adobe.com'
            'adobe-dns-1.adobe.com'
            'adobe-dns-2.adobe.com'
            'adobe-dns-3.adobe.com'
            'adobe-dns-4.adobe.com'
            'lm.licenses.adobe.com'
            'licenses.adobe.com'
            'genuine.adobe.com'
            'ccmdls.adobe.com'
            'cc-api-data.adobe.io'
            'ims-na1.adobelogin.com'
            'na1r.services.adobe.com'
            'prod.adobecc.com'
        )
        Directions      = @('Outbound', 'Inbound')
        Note            = 'Semua aplikasi Adobe yang terpasang ikut diblokir.'
    }

    autodesk = @{
        Id              = 'autodesk'
        Title           = 'Autodesk (AutoCAD, Revit, dll)'
        Source          = 'Autodesk licensing server (autodesk.com)'
        Roots           = (Get-AcVendorRoots -Vendor 'Autodesk')
        FolderPatterns  = @('*')
        AllFolders      = $true
        ExtraFolders    = @(Get-AcCommonRoots -Vendor 'Autodesk Shared')
        ExcludeKeywords = @()
        Domains         = @(
            'registeronce.autodesk.com'
            'register.api.autodesk.com'
            'register.autodesk.com'
            'activation.autodesk.com'
            'genuine-software.autodesk.com'
            'up.autodesk.com'
        )
        Directions      = @('Outbound', 'Inbound')
        Note            = 'Banyak file: proses bisa 1-3 menit. Semua produk Autodesk ikut diblokir.'
    }
}
