package TEST;

import TEST.MockNecessaireDAO;

import objet.Necessaire;

import org.junit.Test;

import java.sql.SQLException;

import static org.junit.Assert.assertTrue;

public class NecessaireDAOTest {

    @Test
    public void testCreateMethod() throws SQLException {
        MockNecessaireDAO mockNecessaireDAO = new MockNecessaireDAO();
        Necessaire entity =new  Necessaire(0,0,0); // Créez un objet Créneaux fictif pour le test
        mockNecessaireDAO.create(entity);
        assertTrue(mockNecessaireDAO.isCreateMethodCalled());
    }

    @Test
    public void testUpdateMethod() throws SQLException {
        MockNecessaireDAO mockNecessaireDAO = new MockNecessaireDAO();
        Necessaire entity =new  Necessaire(0,0,0); // Créez un objet Créneaux fictif pour le test
        mockNecessaireDAO.update(entity);
        assertTrue(mockNecessaireDAO.isUpdateMethodCalled());
    }

    @Test
    public void testDeleteMethod() throws SQLException {
        MockNecessaireDAO mockNecessaireDAO = new MockNecessaireDAO();
        Necessaire entity =new  Necessaire(0,0,0); // Créez un objet Créneaux fictif pour le test
        mockNecessaireDAO.delete(entity);
        assertTrue(mockNecessaireDAO.isDeleteMethodCalled());
    }

    @Test
    public void testSurplusMethod() {
        MockNecessaireDAO mockNecessaireDAO = new MockNecessaireDAO();
        long idCreneau = 123; // Remplacez par l'idCreneau approprié
        mockNecessaireDAO.surplus(idCreneau);
        assertTrue(mockNecessaireDAO.isSurplusMethodCalled());
    }
}
