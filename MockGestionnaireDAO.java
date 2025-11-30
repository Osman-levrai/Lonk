package TEST;

import objet.Gestionnaire;


import java.sql.SQLException;

import DAO.GestionnaireDAO;

public class MockGestionnaireDAO extends GestionnaireDAO {

    private boolean createMethodCalled = false;
    private boolean updateMethodCalled = false;
    private boolean deleteMethodCalled = false;
    private boolean seConnecterMethodCalled = false;

    @Override
    public Gestionnaire create(Gestionnaire entity) throws SQLException {
        // Simulation de la méthode create
        createMethodCalled = true;
        return entity;
    }

    @Override
    public Gestionnaire update(Gestionnaire entity) throws SQLException {
        // Simulation de la méthode update
        updateMethodCalled = true;
        return entity;
    }

    @Override
    public void delete(Gestionnaire entity) throws SQLException {
        // Simulation de la méthode delete
        deleteMethodCalled = true;
    }

    // Simulation de la méthode seConnecter
    public Boolean seConnecter(Gestionnaire obj) throws SQLException {
        seConnecterMethodCalled = true;
        // Retourne une valeur quelconque pour la simulation
        return true;
    }

    // Ajoutez d'autres méthodes simulées au besoin

    // Méthodes pour vérifier si les méthodes ont été appelées
    public boolean isCreateMethodCalled() {
        return createMethodCalled;
    }

    public boolean isUpdateMethodCalled() {
        return updateMethodCalled;
    }

    public boolean isDeleteMethodCalled() {
        return deleteMethodCalled;
    }

    public boolean isSeConnecterMethodCalled() {
        return seConnecterMethodCalled;
    }
}
