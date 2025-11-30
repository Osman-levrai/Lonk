package TEST;
import TEST.MockDonneesLegalesDAO;
import objet.DonnéesLegales;

import org.junit.Test;

import java.sql.SQLException;

import static org.junit.Assert.assertTrue;

public class DonneesLegalesDAOTest {

    @Test
    public void testCreateMethod() throws SQLException {
        MockDonneesLegalesDAO mockDonneesLegalesDAO = new MockDonneesLegalesDAO();
        DonnéesLegales entity = new DonnéesLegales(0, 0, 0, 0); // Créez un objet DonnéesLegales fictif pour le test
        mockDonneesLegalesDAO.create(entity);
        assertTrue(mockDonneesLegalesDAO.isCreateMethodCalled());
    }

    @Test
    public void testUpdateMethod() throws SQLException {
        MockDonneesLegalesDAO mockDonneesLegalesDAO = new MockDonneesLegalesDAO();
        DonnéesLegales entity = new DonnéesLegales(0, 0, 0, 0); // Créez un objet DonnéesLegales fictif pour le test
        mockDonneesLegalesDAO.update(entity);
        assertTrue(mockDonneesLegalesDAO.isUpdateMethodCalled());
    }

    @Test
    public void testDeleteMethod() throws SQLException {
        MockDonneesLegalesDAO mockDonneesLegalesDAO = new MockDonneesLegalesDAO();
        DonnéesLegales entity = new DonnéesLegales(0, 0, 0, 0); // Créez un objet DonnéesLegales fictif pour le test
        mockDonneesLegalesDAO.delete(entity);
        assertTrue(mockDonneesLegalesDAO.isDeleteMethodCalled());
    }

    @Test
    public void testGetByIdMethod() throws SQLException {
        MockDonneesLegalesDAO mockDonneesLegalesDAO = new MockDonneesLegalesDAO();
        long id = 1; // ID fictif pour le test
        mockDonneesLegalesDAO.getByID(id);
        assertTrue(mockDonneesLegalesDAO.isGetByIdMethodCalled());
    }
}
