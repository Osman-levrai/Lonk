package TEST;




import java.sql.SQLException;

import DAO.NecessaireDAO;
import objet.Necessaire;

public class MockNecessaireDAO extends NecessaireDAO {

    private boolean createMethodCalled = false;
    private boolean updateMethodCalled = false;
    private boolean deleteMethodCalled = false;
    private boolean surplusMethodCalled = false;

    public Necessaire create(Necessaire entity) throws SQLException {
        // Simulation de la méthode create
        createMethodCalled = true;
        return entity;
    }

    public Necessaire update(Necessaire entity) throws SQLException {
        // Simulation de la méthode update
        updateMethodCalled = true;
        return entity;
    }

    public void delete(Necessaire entity) throws SQLException {
        // Simulation de la méthode delete
        deleteMethodCalled = true;
    }

    public void surplus(long idCréneau) {
        surplusMethodCalled = true;
        // Ajoutez la logique de simulation si nécessaire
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

    public boolean isSurplusMethodCalled() {
        return surplusMethodCalled;
    }
}
