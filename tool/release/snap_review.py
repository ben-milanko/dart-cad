"""Use the authenticated client shipped with Snapcraft to read revision status."""
import os


def check(revisions, version):
    for row in revisions:
        if row.status not in ('Published', 'Unpublished', 'Rejected', 'AutomaticallyRejected'):
            raise ValueError('Snap revision pending or unknown')
        if row.version == version and row.status == 'Published':
            raise ValueError('Version already published')


if __name__ == '__main__':
    from snapcraft.store import StoreClientCLI
    check(StoreClientCLI().list_releases(snap_name='dartcad').revisions, os.environ['VERSION'])
