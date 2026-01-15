SELECT 
    TRIM(DatabaseName) || '.' || TRIM(TableName) AS tabela,
    ColumnId,
    TRIM(ColumnName) AS kolumna,
    ColumnType,
    CharType,
    ColumnLength,
    CASE 
        WHEN ColumnType IN ('CV', 'CF') THEN
            CASE 
                WHEN CharType = 2 THEN 'VARCHAR2(' || TRIM(ColumnLength) || ' CHAR)'
                WHEN CharType = 1 THEN 'VARCHAR2(' || TRIM(ColumnLength) || ')'
                ELSE 'VARCHAR2(' || TRIM(ColumnLength) || ' CHAR) -- ? CharType'
            END
        WHEN ColumnType IN ('D', 'N') THEN 
            'NUMBER(' || COALESCE(TRIM(DecimalTotalDigits), '18') || 
            CASE WHEN DecimalFractionalDigits > 0 THEN ',' || TRIM(DecimalFractionalDigits) ELSE '' END || ')'
        WHEN ColumnType = 'I1' THEN 'NUMBER(3)'
        WHEN ColumnType = 'I2' THEN 'NUMBER(5)'
        WHEN ColumnType = 'I ' THEN 'NUMBER(10)'
        WHEN ColumnType = 'I8' THEN 'NUMBER(19)'
        WHEN ColumnType = 'F ' THEN 'NUMBER'
        WHEN ColumnType = 'DA' THEN 'DATE'
        WHEN ColumnType = 'TS' THEN 'TIMESTAMP(6)'
        WHEN ColumnType = 'CO' THEN 'CLOB'
        WHEN ColumnType = 'BO' THEN 'BLOB'
        ELSE '-- nieobsługiwany: ' || ColumnType
    END AS typ_oracle,
    
    CASE WHEN Nullable = 'N' THEN 'NOT NULL' ELSE '' END AS not_null
    
FROM DBC.ColumnsV
WHERE DatabaseName = 'twoja_baza'
  AND TableName    = 'twoja_tabela'
ORDER BY ColumnId;
