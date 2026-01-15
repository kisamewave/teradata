
-- Generator DDL Oracle (CLOB end-to-end), kolejność wg ColumnId, Unicode → VARCHAR2(n CHAR)
WITH cols AS (
    SELECT
        c.DatabaseName,
        c.TableName,
        c.ColumnId,
        Trim(c.ColumnName)  AS ColumnName,
        Trim(c.ColumnType)  AS ColumnType,
        c.CharType,
        c.ColumnLength,  -- Teradata: długość w bajtach
        /* Długość w znakach dla Unicode/Kanji/Graphic; dla Latin = ColumnLength */
        CASE 
            WHEN c.CharType IN (2,3,4,5) THEN ((c.ColumnLength + 1) / 2)  -- CEILING(ColumnLength/2)
            ELSE c.ColumnLength
        END AS CharLen,
        c.Nullable,
        c.DecimalTotalDigits,
        c.DecimalFractionalDigits,
        Max(c.ColumnId) Over (PARTITION BY c.DatabaseName, c.TableName) AS MaxColumnId
    FROM DBC.ColumnsV c
    JOIN DBC.TablesV  t
      ON t.DatabaseName = c.DatabaseName
     AND t.TableName    = c.TableName
    WHERE c.DatabaseName = 'DB81_REPORTS'
      AND c.TableName    = 'AD_8835_NALEZY_CIE_SIE_ANALITYKA'  -- usuń, by generować dla wszystkich tabel
      AND t.TableKind    = 'T'
	  AND c.columnname IN (SELECT columnname FROM dbc.columnsv WHERE tablename = 'V_AD_8835_NALEZY_CIE_SIE_ANALITYKA' AND databasename  = 'VD84_CRM')
)
SELECT
    Trim(DatabaseName) || '.' || Trim(TableName) AS tabela_teradata,

    /* Nagłówek jako CLOB */
    Cast('CREATE TABLE ' AS CLOB) ||
    Cast('twoj_oracle_schema.' || Trim(TableName) || Chr(10) || '(' || Chr(10) AS CLOB) ||

    /* Korpus: KOLEJNOŚĆ GWARANTUJE "ORDER BY ColumnId" W XMLAGG */
    XmlSerialize(
      Content
      XmlAgg(
        Cast(
          '    ' || ColumnName || ' ' ||

          /* Mapowanie Teradata → Oracle */
          CASE 
              /* --- Tekstowe --- */
              WHEN ColumnType = 'CV' THEN
                  CASE 
                      WHEN CharType = 1 THEN   -- Latin → BYTE semantics
                          CASE WHEN ColumnLength > 4000
                               THEN 'CLOB'
                               ELSE 'VARCHAR2(' || Trim(ColumnLength) || ' BYTE)'
                          END
                      WHEN CharType IN (2,3,4,5) THEN  -- Unicode/graphic → CHAR semantics (po CharLen)
                          CASE WHEN CharLen > 4000
                               THEN 'CLOB'
                               ELSE 'VARCHAR2(' || Trim(CharLen) || ' CHAR)'
                          END
                      ELSE
                          CASE WHEN CharLen > 4000
                               THEN 'CLOB'
                               ELSE 'VARCHAR2(' || Trim(CharLen) || ' CHAR)'
                          END
                  END

              WHEN ColumnType = 'CF' THEN
                  CASE 
                      WHEN CharType = 1 THEN 'CHAR(' || Trim(ColumnLength) || ' BYTE)'
                      WHEN CharType IN (2,3,4,5) THEN 'CHAR(' || Trim(CharLen) || ' CHAR)'
                      ELSE 'CHAR(' || Trim(CharLen) || ' CHAR)'
                  END

              /* --- LOB-y (opcjonalnie) --- */
              WHEN ColumnType = 'CO' THEN 'CLOB'
              WHEN ColumnType = 'BO' THEN 'BLOB'

              /* --- Integer --- */
              WHEN ColumnType = 'I1'         THEN 'NUMBER(3)'
              WHEN ColumnType = 'I2'         THEN 'NUMBER(5)'
              WHEN ColumnType IN ('I','I ')  THEN 'NUMBER(10)'
              WHEN ColumnType = 'I8'         THEN 'NUMBER(19)'

              /* --- DECIMAL / NUMERIC --- */
              WHEN ColumnType IN ('D','N') THEN
                  'NUMBER(' ||
                  Trim(Coalesce(DecimalTotalDigits, 38)) ||
                  CASE WHEN Coalesce(DecimalFractionalDigits, 0) > 0
                       THEN ',' || Trim(DecimalFractionalDigits) ELSE '' END || ')'

              /* --- FLOAT/DOUBLE --- */
              WHEN ColumnType IN ('F','F ') THEN 'NUMBER'

              /* --- Daty/czas --- */
              WHEN ColumnType = 'DA' THEN 'DATE'
              WHEN ColumnType = 'TS' THEN 'TIMESTAMP(6)'
              WHEN ColumnType = 'AT' THEN 'TIMESTAMP WITH TIME ZONE'
              WHEN ColumnType = 'TZ' THEN 'TIMESTAMP WITH TIME ZONE'
              WHEN ColumnType = 'SZ' THEN 'TIMESTAMP WITH TIME ZONE'

              /* --- VARBYTE/BYTE → RAW/BLOB --- */
              WHEN ColumnType IN ('BF','BV') THEN
                  CASE 
                      WHEN ColumnLength IS NULL THEN 'BLOB'
                      WHEN ColumnLength > 2000 THEN 'BLOB'          -- RAW limit w Oracle = 2000
                      ELSE 'RAW(' || Trim(ColumnLength) || ')'
                  END

              ELSE '-- NIEOBSŁUGIWANY TYP: ' || ColumnType
          END ||

          CASE WHEN Nullable = 'N' THEN ' NOT NULL' ELSE '' END ||

          /* Przecinek tylko pomiędzy wierszami */
          CASE WHEN ColumnId = MaxColumnId THEN Chr(10) ELSE ',' || Chr(10) END
        AS XML)
        ORDER BY ColumnId   -- <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< KOLEJNOŚĆ WYNIKU
      )
      AS CLOB(1048576)   -- duży CLOB, bez limitu 64k
    )

    /* Stopka jako CLOB */
    || Cast(');' AS CLOB) AS ddl_create_table_oracle

FROM cols
GROUP BY DatabaseName, TableName
ORDER BY DatabaseName, TableName;
