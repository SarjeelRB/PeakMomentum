import 'package:flutter_test/flutter_test.dart';
import 'package:peakmomentum/services/family_service.dart';

void main() {
  group('FamilyService username invite helpers', () {
    test('normalizeUsernameInput strips @, trims, and lowercases', () {
      expect(FamilyService.normalizeUsernameInput('@Sameer_01'), 'sameer_01');
      expect(FamilyService.normalizeUsernameInput('  @SARJEEL  '), 'sarjeel');
      expect(FamilyService.normalizeUsernameInput('rahul123'), 'rahul123');
      expect(FamilyService.normalizeUsernameInput(''), '');
    });

    test('FamilyLink.isDirectInvite reflects invitedChildUid presence', () {
      const direct = FamilyLink(
        id: 'l1',
        parentUid: 'p1',
        parentName: 'Sarjeel',
        parentUsername: 'sarjeel',
        childName: '@sameer',
        invitedChildUid: 'c1',
        invitedUsername: 'sameer',
        status: FamilyLinkStatus.pending,
        inviteCode: 'ABCD2345',
      );
      const codeBased = FamilyLink(
        id: 'l2',
        parentUid: 'p1',
        parentName: 'Sarjeel',
        childName: 'Sameer',
        status: FamilyLinkStatus.pending,
        inviteCode: 'XXVGHRDR',
      );

      expect(direct.isDirectInvite, isTrue);
      expect(codeBased.isDirectInvite, isFalse);
      expect(codeBased.formattedCode, 'XXVG-HRDR');
    });
  });
}
