package TEST;

import TEST.MockPossedeSpeDAO;
import objet.PersonnelHospitalier;

import org.junit.Test;

import java.sql.SQLException;
import java.time.LocalDate;

import static org.junit.Assert.assertTrue;

public class PossedeSpeDAOTest {

    @Test
    public void testCreateMethod() throws SQLException {
        MockPossedeSpeDAO mockPossedeSpeDAO = new MockPossedeSpeDAO();
        PersonnelHospitalier entity = new PersonnelHospitalier("test", "test", LocalDate.of(2024, 1, 1), (long) 1); // Créez un objet PersonnelHospitalier fictif pour le test
        mockPossedeSpeDAO.create(entity);
        assertTrue(mockPossedeSpeDAO.isCreateMethodCalled());
    }

    @Test
    public void testUpdateMethod() throws SQLException {
        MockPossedeSpeDAO mockPossedeSpeDAO = new MockPossedeSpeDAO();
        PersonnelHospitalier entity = new PersonnelHospitalier("test", "test", LocalDate.of(2024, 1, 1), (long) 1); // Créez un objet PersonnelHospitalier fictif pour le test
        mockPossedeSpeDAO.update(entity);
        assertTrue(mockPossedeSpeDAO.isUpdateMethodCalled());
    }

    @Test
    public void testDeleteMethod() throws SQLException {
        MockPossedeSpeDAO mockPossedeSpeDAO = new MockPossedeSpeDAO();
        PersonnelHospitalier entity =new PersonnelHospitalier("test", "test", LocalDate.of(2024, 1, 1), (long) 1); // Créez un objet PersonnelHospitalier fictif pour le test
        mockPossedeSpeDAO.delete(entity);
        assertTrue(mockPossedeSpeDAO.isDeleteMethodCalled());
    }
}
