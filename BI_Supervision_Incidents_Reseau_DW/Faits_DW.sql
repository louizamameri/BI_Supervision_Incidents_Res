-- Proposition pour une base de test neuve, après creation_DW.sql.
-- Déduite du schéma et des métadonnées SSIS du package 03.
-- Non exécutée sur SQL Server. Ne remplace aucune table existante.
USE BI_Supervision_Incidents_Reseau_DW;
GO
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
IF DB_NAME() <> N'BI_Supervision_Incidents_Reseau_DW'
 THROW 51001, N'Base DW attendue.', 1;
IF OBJECT_ID(N'dbo.FAIT_PERFORMANCE') IS NOT NULL OR OBJECT_ID(N'dbo.FAIT_INCIDENT_MAINTENANCE') IS NOT NULL
 THROW 51002, N'Table de faits déjà présente. Aucune modification.', 1;
BEGIN TRY
 BEGIN TRANSACTION;
 CREATE TABLE dbo.FAIT_PERFORMANCE (
  id_releve INT NOT NULL PRIMARY KEY,
  id_date INT NOT NULL REFERENCES dbo.DIM_DATE(id_date),
  id_heure INT NOT NULL REFERENCES dbo.DIM_HEURE(id_heure),
  id_equipement_dw INT NOT NULL REFERENCES dbo.DIM_EQUIPEMENT(id_equipement_dw),
  cpu DECIMAL(5,2) NOT NULL CHECK(cpu BETWEEN 0 AND 100),
  memoire DECIMAL(5,2) NOT NULL CHECK(memoire BETWEEN 0 AND 100),
  trafic DECIMAL(12,2) NOT NULL CHECK(trafic >= 0),
  latence DECIMAL(10,2) NOT NULL CHECK(latence >= 0),
  CONSTRAINT UQ_Releve_Grain UNIQUE(id_equipement_dw,id_date,id_heure)
 );
 CREATE TABLE dbo.FAIT_INCIDENT_MAINTENANCE (
  id_evenement INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
  type_evenement NVARCHAR(20) NOT NULL,
  code_intervention NVARCHAR(100) NULL,
  id_date_evenement INT NOT NULL REFERENCES dbo.DIM_DATE(id_date),
  id_date_cloture INT NULL REFERENCES dbo.DIM_DATE(id_date),
  id_equipement_dw INT NOT NULL REFERENCES dbo.DIM_EQUIPEMENT(id_equipement_dw),
  id_incident_dw INT NOT NULL REFERENCES dbo.DIM_INCIDENT(id_incident_dw),
  id_intervention_dw INT NULL REFERENCES dbo.DIM_INTERVENTION(id_intervention_dw),
  nb_incidents INT NOT NULL,
  duree_resolution DECIMAL(10,2) NULL,
  nb_interventions INT NOT NULL,
  duree_intervention INT NULL,
  cout_intervention DECIMAL(12,2) NULL,
  CHECK(type_evenement IN (N'Incident',N'Intervention')),
  CHECK((type_evenement=N'Incident' AND nb_incidents=1 AND nb_interventions=0)
     OR (type_evenement=N'Intervention' AND nb_incidents=0 AND nb_interventions=1)),
  CHECK((type_evenement=N'Incident' AND id_intervention_dw IS NULL AND code_intervention IS NULL
           AND duree_intervention IS NULL AND cout_intervention IS NULL)
     OR (type_evenement=N'Intervention' AND id_intervention_dw IS NOT NULL AND code_intervention IS NOT NULL
           AND id_date_cloture IS NULL AND duree_resolution IS NULL)),
  CHECK((id_date_cloture IS NULL AND duree_resolution IS NULL)
     OR (id_date_cloture IS NOT NULL AND duree_resolution IS NOT NULL)),
  CHECK(duree_resolution IS NULL OR duree_resolution>=0),
  CHECK(duree_intervention IS NULL OR duree_intervention>=0),
  CHECK(cout_intervention IS NULL OR cout_intervention>=0)
 );
 CREATE UNIQUE INDEX UX_Evenement_Incident ON dbo.FAIT_INCIDENT_MAINTENANCE(id_incident_dw)
 WHERE type_evenement=N'Incident';
 CREATE UNIQUE INDEX UX_Evenement_Intervention ON dbo.FAIT_INCIDENT_MAINTENANCE(code_intervention)
 WHERE type_evenement=N'Intervention';
 COMMIT TRANSACTION;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
 THROW;
END CATCH;
GO
