"
I check that `LmLayoutStudioPresenter` shows one editor per parameter of the selected layout, edits a new layout of the selected class, and draws the preview again when a parameter or the sample changes.
"
Class {
	#name : 'LmLayoutStudioPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'studio'
	],
	#category : 'Laymina-Spec2-Tests',
	#package : 'Laymina-Spec2-Tests'
}

{ #category : 'running' }
LmLayoutStudioPresenterTest >> setUp [

	super setUp.
	studio := LmLayoutStudioPresenter new
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testDrawingShowsItsTime [

	self assert: (studio drawingTimeText matchesRegex: 'Drawn in \d+ ms; .*')
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testDrawingShowsTheMetricsOfTheSample [

	studio selectLayoutClass: LmCircleLayout.
	self assert: (studio drawingTimeText endsWith: studio sampleGraph computeLayout metrics summary)
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testEditingANestedParameterDrawsThePreviewAgain [

	| before arrangementEditor |
	studio selectLayoutClass: LmComponentsLayout.
	studio selectSampleSize: #sampleMedium.
	before := studio previewElement.
	arrangementEditor := studio editors detect: [ :each | each parameter selector = #arrangementLayout ].
	(arrangementEditor nestedEditors detect: [ :each | each parameter selector = #maximumLength ]) enter: 100.
	self deny: studio previewElement extent equals: before extent
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testEditingANumberKeepsTheParametersTable [

	| gapEditor |
	studio selectLayoutClass: LmGridLayout.
	gapEditor := studio editors detect: [ :each | each parameter selector = #horizontalGap ].
	studio parametersTable selectItem: gapEditor.
	gapEditor enter: 30.
	self assert: studio parametersTable selectedItem identicalTo: gapEditor
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testEditingAParameterChangesTheEditedLayout [

	studio selectLayoutClass: LmGridLayout.
	(studio editors detect: [ :each | each parameter selector = #horizontalGap ]) enter: 30.
	self assert: studio editedLayout horizontalGap equals: 30
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testEditingAParameterDrawsThePreviewAgain [

	| before |
	studio selectLayoutClass: LmGridLayout.
	before := studio previewElement.
	(studio editors detect: [ :each | each parameter selector = #columns ]) enter: 2.
	self deny: studio previewElement extent equals: before extent
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testEditingAParameterUpdatesTheMetrics [

	| before |
	studio selectLayoutClass: LmCircleLayout.
	before := studio drawingTimeText copyAfter: $;.
	(studio editors detect: [ :each | each parameter selector = #minimumRadius ]) enter: 500.
	self deny: (studio drawingTimeText copyAfter: $;) equals: before
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testEveryLayoutDrawsItsSmallSample [

	LmLayout namedLayoutClasses do: [ :each |
		studio selectLayoutClass: each.
		self assert: studio previewElement hasChildren description: each name ]
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testNestedEditorsAreChildrenOfTheirLayoutEditor [

	| componentEditor |
	studio selectLayoutClass: LmComponentsLayout.
	componentEditor := studio editors detect: [ :each | each parameter selector = #componentLayout ].
	componentEditor enter: LmGridLayout new.
	self
		assert: ((studio parametersTable childrenFor: componentEditor) collect: [ :each | each parameter selector ] as: Array)
		equals: (LmGridLayout parameters collect: [ :each | each selector ] as: Array)
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testParametersTableListsTheEditors [

	studio selectLayoutClass: LmComponentsLayout.
	self assert: studio parametersTable roots asArray equals: studio editors asArray
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testPreviewSpaceShowsThePreview [

	studio selectLayoutClass: LmGridLayout.
	self assert: studio previewSpace root children first contentElement identicalTo: studio previewElement
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testSelectingALayoutEditsANewLayoutOfThatClass [

	studio selectLayoutClass: LmGridLayout.
	self assert: studio editedLayout class equals: LmGridLayout.
	self assert: studio editedLayout horizontalGap equals: 10
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testSelectingALayoutShowsItsSample [

	studio selectLayoutClass: LmTreeMapLayout.
	self assert: studio sampleGraph nodes size equals: LmTreeMapLayout sampleSmall nodes size.
	self assert: studio editedLayout identicalTo: studio sampleGraph layout.
	self assert: studio editedLayout extent equals: LmTreeMapLayout sampleLayout extent
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testSelectingALayoutShowsOneEditorPerParameter [

	studio selectLayoutClass: LmGridLayout.
	self
		assert: (studio editors collect: [ :each | each parameter selector ] as: Array)
		equals: (LmGridLayout parameters collect: [ :each | each selector ] as: Array)
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testSelectingASizeDrawsTheSampleOfThatSize [

	| before |
	studio selectLayoutClass: LmGridLayout.
	before := studio previewElement.
	studio selectSampleSize: #sampleMedium.
	self deny: studio previewElement identicalTo: before.
	self assert: studio sampleGraph nodes size equals: LmGridLayout sampleMedium nodes size
]
