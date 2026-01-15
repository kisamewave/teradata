SELECT 
    TRIM(c.DatabaseName) || '.' || TRIM(c.TableName) AS tabela_teradata,
    
    'CREATE TABLE ' ||
    -- możesz zmienić nazwę schematu w Oracle
    'twoj_oracle_schema.' || TRIM(c.TableName) || 
    CHR(10) || '(' || CHR(10) ||
    
    LISTAGG(
        '    ' || 
        TRIM(c.ColumnName) || ' ' ||
        
        CASE 
            WHEN c.ColumnType IN ('CV', 'CF') THEN
                CASE 
                    WHEN c.CharType = 2 THEN 'VARCHAR2(' || TRIM(c.ColumnLength) || ' CHAR)'
                    WHEN c.CharType = 1 THEN 'VARCHAR2(' || TRIM(c.ColumnLength) || ')'           -- Latin → BYTE
                    WHEN c.CharType IN (3,4,5) THEN 'VARCHAR2(' || TRIM(c.ColumnLength) || ' CHAR)'  -- Kanji itd. → traktujemy jak unicode
                    ELSE '-- nieznany CharType ' || TRIM(c.CharType) || ' → sprawdź ręcznie'
                END ||
                CASE WHEN c.ColumnType = 'CF' THEN '' ELSE '' END   -- CF to fixed, ale w Oracle i tak VARCHAR2
                
            WHEN c.ColumnType = 'CO' THEN 'CLOB'
            WHEN c.ColumnType = 'BO' THEN 'BLOB'
            
            WHEN c.ColumnType = 'I1' THEN 'NUMBER(3)'
            WHEN c.ColumnType = 'I2' THEN 'NUMBER(5)'
            WHEN c.ColumnType = 'I ' THEN 'NUMBER(10)'
            WHEN c.ColumnType = 'I8' THEN 'NUMBER(19)'
            
            WHEN c.ColumnType IN ('D', 'N') THEN 
                'NUMBER(' || 
                TRIM(c.DecimalTotalDigits) || 
                CASE WHEN c.DecimalFractionalDigits > 0 THEN ',' || TRIM(c.DecimalFractionalDigits) ELSE '' END ||
                ')'
                
            WHEN c.ColumnType = 'F ' THEN 'NUMBER'                -- FLOAT / DOUBLE
            WHEN c.ColumnType = 'DA' THEN 'DATE'
            WHEN c.ColumnType = 'TS' THEN 'TIMESTAMP(6)'
            WHEN c.ColumnType = 'AT' THEN 'TIMESTAMP WITH TIME ZONE'
            
            WHEN c.ColumnType = 'BF' THEN 'RAW(' || TRIM(c.ColumnLength) || ')'
            WHEN c.ColumnType = 'BV' THEN 'RAW(' || TRIM(c.ColumnLength) || ')'
            
            ELSE '-- NIEOBSŁUGIWANY TYP: ' || c.ColumnType
        END ||
        
        CASE 
            WHEN c.Nullable = 'N' THEN ' NOT NULL'
            ELSE ''
        END,
        
        ',' || CHR(10)
    ) WITHIN GROUP (ORDER BY c.ColumnId) ||
    
    CHR(10) || ');'   AS ddl_create_table_oracle

FROM DBC.ColumnsV c
WHERE c.DatabaseName = 'twoja_baza_danych'          -- ← zmień
  AND c.TableName    = 'twoja_tabela'               -- ← zmień   lub usuń warunek dla wszystkich tabel
  -- AND c.ColumnName LIKE '%fee%'                  -- opcjonalny filtr
  AND c.TableKind = 'T'                             -- tylko zwykłe tabele

GROUP BY c.DatabaseName, c.TableName
ORDER BY c.DatabaseName, c.TableName;