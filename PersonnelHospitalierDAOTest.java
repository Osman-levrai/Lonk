package TEST;
import TEST.MockPersonnelHospitalierDAO;
import objet.PersonnelHospitalier;
import org.junit.Test;

import java.sql.SQLException;
import java.time.LocalDate;

import static org.junit.Assert.assertTrue;

public class PersonnelHospitalierDAOTest {

    @Test
    public void testCreateMethod() throws SQLException {
        MockPersonnelHospitalierDAO mockPersonnelHospitalierDAO = new MockPersonnelHospitalierDAO();
        PersonnelHospitalier entity = new PersonnelHospitalier("test", "test", LocalDate.of(2024, 1, 1), (long) 1); // Créez un objet PersonnelHospitalier fictif pour le test
        mockPersonnelHospitalierDAO.create(entity);
        assertTrue(mockPersonnelHospitalierDAO.isCreateMethodCalled());
    }

    @Test
    public void testUpdateMethod() throws SQLException {
        MockPersonnelHospitalierDAO mockPersonnelHospitalierDAO = new MockPersonnelHospitalierDAO();
        PersonnelHospitalier entity = new PersonnelHospitalier("test", "test", LocalDate.of(2024, 1, 1), (long) 1);// Créez un objet PersonnelHospitalier fictif pour le test
        mockPersonnelHospitalierDAO.update(entity);
        assertTrue(mockPersonnelHospitalierDAO.isUpdateMethodCalled());
    }

    @Test
    public void testDeleteMethod() throws SQLException {
        MockPersonnelHospitalierDAO mockPersonnelHospitalierDAO = new MockPersonnelHospitalierDAO();
        PersonnelHospitalier entity = new PersonnelHospitalier("test", "test", LocalDate.of(2024, 1, 1), (long) 1);// Créez un objet PersonnelHospitalier fictif pour le test
        mockPersonnelHospitalierDAO.delete(entity);
        assertTrue(mockPersonnelHospitalierDAO.isDeleteMethodCalled());
    }
}
