package TEST;

import objet.DonnéesLegales;


import java.sql.SQLException;

import DAO.DonneesLegalesDAO;


public class MockDonneesLegalesDAO extends DonneesLegalesDAO {

    private boolean createMethodCalled = false;
    private boolean updateMethodCalled = false;
    private boolean deleteMethodCalled = false;
    private boolean getByIdMethodCalled = false;

    @Override
    public DonnéesLegales create(DonnéesLegales entity) throws SQLException {
        // Simulation de la méthode create
        createMethodCalled = true;
        return entity;
    }

    @Override
    public DonnéesLegales update(DonnéesLegales entity) throws SQLException {
        // Simulation de la méthode update
        updateMethodCalled = true;
        return entity;
    }

    @Override
    public void delete(DonnéesLegales entity) throws SQLException {
        // Simulation de la méthode delete
        deleteMethodCalled = true;
    }

    @Override
    public DonnéesLegales getByID(long id) throws SQLException {
        // Simulation de la méthode getByID
        getByIdMethodCalled = true;
        return super.getByID(id);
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

    public boolean isGetByIdMethodCalled() {
        return getByIdMethodCalled;
    }
}
