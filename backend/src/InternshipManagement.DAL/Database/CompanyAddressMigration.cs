namespace InternshipManagement.DAL.Database;

public static class CompanyAddressMigration
{
    public static IReadOnlyList<string> Statements { get; } = new[] {
        "IF COL_LENGTH('CONGTY', 'DiaChi') IS NULL ALTER TABLE CONGTY ADD DiaChi NVARCHAR(500) NULL;",
        "IF COL_LENGTH('CONGTY', 'MaSoThue') IS NULL ALTER TABLE CONGTY ADD MaSoThue NVARCHAR(30) NULL;",
        "IF COL_LENGTH('DEXUATTHUCTAPTUTIM', 'MaSoThue') IS NULL ALTER TABLE DEXUATTHUCTAPTUTIM ADD MaSoThue NVARCHAR(30) NULL;"
    };
}
