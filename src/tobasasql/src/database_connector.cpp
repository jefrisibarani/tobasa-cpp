#include <tobasa/crypt.h>

#if defined(TOBASA_SQL_USE_SQLITE)
   #include <sqlite3.h>
#endif
#if defined(TOBASA_SQL_USE_MYSQL)
   #if __has_include(<mysql/mysql.h>)
      #include <mysql/mysql.h>
   #else
      #include <mysql.h>
   #endif
#endif
#if defined(TOBASA_SQL_USE_PGSQL)
   #include <libpq-fe.h>
#endif

#include "tobasasql/sql_util.h"
#include "tobasasql/database_connector.h"

namespace tbs {
namespace sql {

DatabaseConnector::DatabaseConnector(const conf::ConnectorOption& dbConnOption, const std::string& name)
   : DatabaseConnectorBase(name)
   , _dbConnOption(dbConnOption)
{
   _dbOption = _dbConnOption.production;
   if (_dbConnOption.environment == "development") {
      _dbOption = _dbConnOption.development;
   }

#if defined(TOBASA_SQL_USE_ADODB) && defined(_MSC_VER)
   // Initialize COM
   if (_dbOption.dbDriver == BackendType::adodb)
   {
      if ( FAILED(::CoInitializeEx(NULL, COINIT_MULTITHREADED)) )
         Logger::logD("[sql] Initializing ADODB COM library has failed");
      else
         Logger::logD("[sql] Initializing ADODB COM library");
   }
#endif
}

DatabaseConnector::~DatabaseConnector()
{
   disconnect();

#if defined(TOBASA_SQL_USE_PGSQL)
   _pPgsqlConn = nullptr;
#endif

#if defined(TOBASA_SQL_USE_SQLITE)
   _pSqliteConn = nullptr;
#endif

#if defined(TOBASA_SQL_USE_ADODB) && defined(_MSC_VER)
   _pAdodbConn = nullptr;
#endif

#if defined(TOBASA_SQL_USE_ODBC)
   _pOdbcConn = nullptr;
#endif

#if defined(TOBASA_SQL_USE_MYSQL)
   _pMysqlConn = nullptr;
#endif

#if defined(TOBASA_SQL_USE_ADODB) && defined(_MSC_VER)
   // Uninitialize COM
   if (_dbOption.dbDriver == BackendType::adodb)
   {
      Logger::logD("[sql] Uninitializing ADODB COM library");
      ::CoUninitialize();
   }
#endif

   Logger::logD("[sql] DatabaseConnector destroyed");
}

bool DatabaseConnector::connect()
{
   auto connString = _dbConnOption.connectionStringIsComplete
      ? _dbOption.connectionString
      : getConnectionString(_dbOption, _dbConnOption.securitySalt);

   return std::visit(
      [&](auto& conn)
      {
         if (conn->backendType() == _dbOption.dbDriver)
         {
            conn->setLogSqlQuery(_dbConnOption.logSqlQuery);
            conn->setLogSqlQueryInternal(_dbConnOption.logInternalSqlQuery);
            conn->setLogExecuteStatus(_dbConnOption.logSqlQuery);
            bool ok = conn->connect(connString);
            if (ok)
            {
#if defined(TOBASA_SQL_USE_SQLITE)
               if (conn->backendType() == BackendType::sqlite)
               {
                  conn->executeVoid("PRAGMA foreign_keys = ON;");
                  // Database locked can be avoided by setting busy_timeout
                  // or set journal_mode = WAL
                  conn->executeVoid("PRAGMA busy_timeout = 6000;");
                  conn->executeVoid("PRAGMA journal_mode = WAL;");
               }
#endif
            }
            return ok;
         }
         else
            return false;
      }, _sqlConnPtrVariant);
}

bool DatabaseConnector::disconnect()
{
   return std::visit(
      [&](auto& conn)
      {
         if (conn->backendType() == _dbOption.dbDriver) {
            return conn->disconnect();
         }
         else
            return true;
      }, _sqlConnPtrVariant);
}

bool DatabaseConnector::connected()
{
   return std::visit(
      [&](auto& conn)
      {
         if (conn->backendType() == _dbOption.dbDriver)
         {
            bool isOk = conn->status() == ConnectionStatus::ok;
            return isOk;
         }
         else
            return false;
      }, _sqlConnPtrVariant);
}

void DatabaseConnector::initSqlDriver()
{
   using namespace sql;
   switch (_dbOption.dbDriver)
   {

#if defined(TOBASA_SQL_USE_PGSQL)
   case BackendType::pgsql:
      {
         _sqlDriverVariant  = _pgsqlDriver;
         _pPgsqlConn        = std::make_shared<SqlConnection<PgsqlDriver>>();
         _sqlConnPtrVariant = _pPgsqlConn;
         break;
      }
#endif

#if defined(TOBASA_SQL_USE_SQLITE)
   case BackendType::sqlite:
      {
         _sqlDriverVariant  = _sqliteDriver;
         _pSqliteConn       = std::make_shared<SqlConnection<SqliteDriver>>();
         _sqlConnPtrVariant = _pSqliteConn;
         break;
      }
#endif

#if defined(TOBASA_SQL_USE_ADODB) && defined(_MSC_VER)
   case BackendType::adodb:
      {
         _sqlDriverVariant  = _adodbDriver;
         _pAdodbConn        = std::make_shared<SqlConnection<AdodbDriver>>();
         _sqlConnPtrVariant = _pAdodbConn;
         break;
      }
#endif

#if defined(TOBASA_SQL_USE_ODBC)
   case BackendType::odbc:
      {
         _sqlDriverVariant  = _odbcDriver;
         _pOdbcConn         = std::make_shared<SqlConnection<OdbcDriver>>();
         _sqlConnPtrVariant = _pOdbcConn;
         break;
      }
#endif

#if defined(TOBASA_SQL_USE_MYSQL)
   case BackendType::mysql:
      {
         _sqlDriverVariant  = _mysqlDriver;
         _pMysqlConn        = std::make_shared<SqlConnection<MysqlDriver>>();
         _sqlConnPtrVariant = _pMysqlConn;
         break;
      }
#endif

   default:
      throw AppException("Unknown SQL driver type");
      break;
   }
}

bool DatabaseConnector::testConnection()
{
   return std::visit(
      [&](auto& conn)
      {
         if (conn->backendType() == _dbOption.dbDriver)
            return conn->executeVoid("SELECT 1;");
         else
            return false;
      }, _sqlConnPtrVariant);
}


bool DatabaseConnector::isTranscationActive()
{
   return std::visit(
      [&](auto& conn)
      {
         if (conn->backendType() == _dbOption.dbDriver)
            return conn->isTranscationActive();
         return false;
      }, _sqlConnPtrVariant);
}


bool DatabaseConnector::beginTransaction()
{
   return std::visit(
      [&](auto& conn)
      {
         try
         {
            if (conn->backendType() == _dbOption.dbDriver) 
               return conn->startTransaction();
         }
         catch(const std::exception& e) {
            Logger::logT("[sql] exec BEGIN, error: {}", e.what());
         }
         return false;
      }, _sqlConnPtrVariant
   );
}

bool DatabaseConnector::commitTransaction()
{
   return std::visit(
      [&](auto& conn)
      {
         try
         {
            if (conn->backendType() == _dbOption.dbDriver) 
               return conn->commitTransaction();
         }
         catch(const std::exception& e) {
            Logger::logT("[sql] exec COMMIT error: {}", e.what());
         }
         return false;
      }, _sqlConnPtrVariant
   );
}

bool DatabaseConnector::rollbackTransaction()
{
   return std::visit(
      [&](auto& conn)
      {
         try
         {
            if (conn->backendType() == _dbOption.dbDriver) 
               return conn->rollbackTransaction();
         }
         catch(const std::exception& e) {
            Logger::logT("[sql] exec ROLLBACK, error: {}", e.what());
         }
         return false;
      }, _sqlConnPtrVariant
   );
}

bool DatabaseConnector::resetTransactionForPool() noexcept
{
   try
   {
      if (!connected())
         return disconnect();

      if (!isTranscationActive() || rollbackTransaction())
         return true;
   }
   catch (...)
   {
   }

   return disconnect();
}

SqlConnectionPtrVariant& DatabaseConnector::sqlConnPtrVariant()
{
   return _sqlConnPtrVariant;
}

SqlDriverVariant& DatabaseConnector::getSqlDriverVariant()
{
   return _sqlDriverVariant;
}

conf::ConnectorOption DatabaseConnector::option()
{
   return _dbConnOption;
}

} // namespace sql
} // namespace tbs