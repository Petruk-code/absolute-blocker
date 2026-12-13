# ===========================================================================
#  KATALOG PRODUK
#  Satu tempat untuk mengatur semua yang perlu diblokir.
#  Setelah diubah, jalankan:  pwsh -File build.ps1
# ===========================================================================

$AcCatalog = @{
    sap2000 = @{
        Id             = 'sap2000'
        ShortName      = 'SAP2000'
        Title          = 'CSI SAP2000'
        Source         = 'CSi license server (csiamerica.com)'
        FolderPatterns = @('SAP2000 *', 'SAP2000')
        ExcludeKeywords = @()
        Domains        = @(
            'license.csiamerica.com'
            'licensing.computersandstructures.com'
            'activation.csiamerica.com'
        )
        Directions     = @('Outbound', 'Inbound')
    }

    etabs = @{
        Id             = 'etabs'
        ShortName      = 'ETABS'
        Title          = 'CSI ETABS'
        Source         = 'CSi license server (csiamerica.com)'
        FolderPatterns = @('ETABS *', 'ETABS')
        ExcludeKeywords = @()
        Domains        = @(
            'license.csiamerica.com'
            'licensing.computersandstructures.com'
            'activation.csiamerica.com'
        )
        Directions     = @('Outbound', 'Inbound')
    }
}
