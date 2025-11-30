package TEST;

import objet.Creneaux;



import java.sql.SQLException;

import DAO.CreneauxDAO;


public class MockCreneauxDAO extends CreneauxDAO {

    private boolean createMethodCalled = false;
    private boolean updateMethodCalled = false;
    private boolean deleteMethodCalled = false;

    public Creneaux create(Creneaux entity) throws SQLException {
        // Simulation de la méthode create
        createMethodCalled = true;
        return entity;
    }

    public Creneaux update(Creneaux entity) throws SQLException {
        // Simulation de la méthode update
        updateMethodCalled = true;
        return entity;
    }

    public void delete(Creneaux entity) throws SQLException {
        // Simulation de la méthode delete
        deleteMethodCalled = true;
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
}
