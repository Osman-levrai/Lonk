package TEST;

import TEST.MockGestionnaireDAO;
import objet.Gestionnaire;
import org.junit.Test;

import java.sql.SQLException;

import static org.junit.Assert.assertTrue;

public class GestionnaireDAOTest {

    @Test
    public void testCreateMethod() throws SQLException {
        MockGestionnaireDAO mockGestionnaireDAO = new MockGestionnaireDAO();
        Gestionnaire entity = new Gestionnaire(null, null); // Créez un objet Gestionnaire fictif pour le test
        mockGestionnaireDAO.create(entity);
        assertTrue(mockGestionnaireDAO.isCreateMethodCalled());
    }

    @Test
    public void testUpdateMethod() throws SQLException {
        MockGestionnaireDAO mockGestionnaireDAO = new MockGestionnaireDAO();
        Gestionnaire entity = new Gestionnaire(null, null); // Créez un objet Gestionnaire fictif pour le test
        mockGestionnaireDAO.update(entity);
        assertTrue(mockGestionnaireDAO.isUpdateMethodCalled());
    }

    @Test
    public void testDeleteMethod() throws SQLException {
        MockGestionnaireDAO mockGestionnaireDAO = new MockGestionnaireDAO();
        Gestionnaire entity = new Gestionnaire(null, null); // Créez un objet Gestionnaire fictif pour le test
        mockGestionnaireDAO.delete(entity);
        assertTrue(mockGestionnaireDAO.isDeleteMethodCalled());
    }

    @Test
    public void testSeConnecterMethod() throws SQLException {
        MockGestionnaireDAO mockGestionnaireDAO = new MockGestionnaireDAO();
        Gestionnaire entity = new Gestionnaire(null, null); // Créez un objet Gestionnaire fictif pour le test
        mockGestionnaireDAO.seConnecter(entity);
        assertTrue(mockGestionnaireDAO.isSeConnecterMethodCalled());
    }
}
