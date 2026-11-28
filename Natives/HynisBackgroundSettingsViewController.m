#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import "HynisBackground.h"
#import "HynisBackgroundSettingsViewController.h"
#import "ios_uikit_bridge.h"
#import "utils.h"

typedef NS_ENUM(NSInteger, HynisBackgroundSection) {
    HynisBackgroundSectionMedia = 0,
    HynisBackgroundSectionSound,
    HynisBackgroundSectionCount
};

typedef NS_ENUM(NSInteger, HynisBackgroundMediaRow) {
    HynisBackgroundRowCurrent = 0,
    HynisBackgroundRowChooseVideo,
    HynisBackgroundRowChooseImage,
    // Only shown while a background is set.
    HynisBackgroundRowRemove
};

@interface HynisBackgroundSettingsViewController () <UIDocumentPickerDelegate>
@property (nonatomic) BOOL pickingVideo;

- (void)presentPickerForVideo:(BOOL)video;
- (void)soundToggled:(UISwitch *)sender;
@end

@implementation HynisBackgroundSettingsViewController

- (instancetype)init {
    // The same grouped look as the other settings panes.
    return [super initWithStyle:UITableViewStyleInsetGrouped];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [HynisBackground applyTransparencyToScreen:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = localize(@"preference.title.background", nil);
}

#pragma mark - Table view

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return HynisBackgroundSectionCount;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == HynisBackgroundSectionSound) {
        return 1;
    }
    return [HynisBackground hasBackground] ? HynisBackgroundRowRemove + 1 : HynisBackgroundRowRemove;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == HynisBackgroundSectionSound) {
        return localize(@"background.footer.sound", nil);
    }
    return nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == HynisBackgroundSectionSound) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
        cell.textLabel.text = localize(@"background.video_sound", nil);
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        UISwitch *toggle = [[UISwitch alloc] init];
        toggle.on = [HynisBackground videoSoundEnabled];
        [toggle addTarget:self action:@selector(soundToggled:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle;
        return cell;
    }

    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    switch (indexPath.row) {
        case HynisBackgroundRowCurrent:
            cell.textLabel.text = localize(@"background.current", nil);
            cell.detailTextLabel.text = [HynisBackground currentBackgroundTitle];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            break;
        case HynisBackgroundRowChooseVideo:
            cell.textLabel.text = localize(@"background.choose_video", nil);
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            break;
        case HynisBackgroundRowChooseImage:
            cell.textLabel.text = localize(@"background.choose_image", nil);
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            break;
        default:
            cell.textLabel.text = localize(@"background.remove", nil);
            cell.textLabel.textColor = UIColor.systemRedColor;
            break;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section != HynisBackgroundSectionMedia) {
        return;
    }
    switch (indexPath.row) {
        case HynisBackgroundRowChooseVideo:
            [self presentPickerForVideo:YES];
            break;
        case HynisBackgroundRowChooseImage:
            [self presentPickerForVideo:NO];
            break;
        case HynisBackgroundRowRemove:
            [HynisBackground removeBackground];
            [tableView reloadData];
            break;
        default:
            break;
    }
}

#pragma mark - Actions

- (void)soundToggled:(UISwitch *)sender {
    [HynisBackground setVideoSoundEnabled:sender.isOn];
}

- (void)presentPickerForVideo:(BOOL)video {
    self.pickingVideo = video;
    UTType *type = video ? UTTypeMovie : UTTypeImage;
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[type]];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

#pragma mark - UIDocumentPickerDelegate

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) {
        return;
    }
    __weak typeof(self) weakSelf = self;
    [HynisBackground importFileAtURL:url isVideo:self.pickingVideo completion:^(BOOL success) {
        if (!success) {
            showDialog(localize(@"Error", nil), localize(@"background.import_failed", nil));
        }
        [weakSelf.tableView reloadData];
    }];
}

@end
