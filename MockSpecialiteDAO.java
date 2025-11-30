package TEST;


import objet.Specialite;


import java.sql.SQLException;

import DAO.SpecialiteDAO;

public class MockSpecialiteDAO extends SpecialiteDAO {

    private boolean createMethodCalled = false;
    private boolean updateMethodCalled = false;
    private boolean deleteMethodCalled = false;

    @Override
    public Specialite create(Specialite entity) throws SQLException {
        // Simulation de la méthode create
        createMethodCalled = true;
        return entity;
    }

    @Override
    public Specialite update(Specialite entity) throws SQLException {
        // Simulation de la méthode update
        updateMethodCalled = true;
        return entity;
    }

    @Override
    public void delete(Specialite entity) throws SQLException {
        // Simulation de la méthode delete
        deleteMethodCalled = true;
    }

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
}
