SELECT 
    TRIM(DatabaseName) || '.' || TRIM(TableName)                      AS tabela,
    'CREATE TABLE ' || TRIM(DatabaseName) || '.' || TRIM(TableName) || ' (' ||
    TRIM(
        LISTAGG(
            TRIM(ColumnName) || ' ' ||
            CASE 
                WHEN ColumnType = 'CV' THEN 'VARCHAR2(' || TRIM(ColumnLength) || ')' 
                WHEN ColumnType = 'CF' THEN 'CHAR(' || TRIM(ColumnLength) || ')' 
                WHEN ColumnType = 'I'  THEN 'NUMBER(10)' 
                WHEN ColumnType = 'I8' THEN 'NUMBER(19)' 
                WHEN ColumnType = 'I2' THEN 'NUMBER(5)' 
                WHEN ColumnType = 'I1' THEN 'NUMBER(3)' 
                WHEN ColumnType IN ('D','N') THEN 
                    'NUMBER(' || TRIM(DecimalTotalDigits) || ',' || TRIM(DecimalFractionalDigits) || ')' 
                WHEN ColumnType = 'F'  THEN 'NUMBER' 
                WHEN ColumnType = 'DA' THEN 'DATE' 
                WHEN ColumnType = 'TS' THEN 'TIMESTAMP' 
                WHEN ColumnType = 'AT' THEN 'TIMESTAMP WITH TIME ZONE' 
                WHEN ColumnType IN ('CO','BO') THEN 'BLOB' 
                WHEN ColumnType IN ('BF','BV') THEN 'RAW(' || TRIM(ColumnLength) || ')' 
                ELSE 'VARCHAR2(4000)' 
            END ||
            CASE WHEN Nullable = 'Y' THEN '' ELSE ' NOT NULL' END,
            ',' || CHR(10) || '    '
        ) WITHIN GROUP (ORDER BY ColumnId)
    ) || CHR(10) || ');'   AS create_table_oracle
FROM DBC.ColumnsV
WHERE DatabaseName = 'TwojaBaza'
  AND TableKind = 'T'   -- tylko zwykłe tabele (można dodać inne)
GROUP BY DatabaseName, TableName
ORDER BY DatabaseName, TableName;