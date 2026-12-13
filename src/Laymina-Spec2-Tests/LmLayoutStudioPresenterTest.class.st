"
I check that `LmLayoutStudioPresenter` shows one editor per parameter of the selected layout, edits a new layout of the selected class, draws the preview again when a parameter, the sample or a drawing option changes, shows the settings of the graph, the edited layout and each box of a nested sample as rows, shows the preview in its window with the highlight on hover, and lays it out again without building new elements.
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

{ #category : 'helpers' }
LmLayoutStudioPresenterTest >> boxRow [
	"Answer the row of the box of the collection classes in the nested sample."

	^ studio parametersTable roots detect: [ :each | each labelText = 'Collections' ]
]

{ #category : 'helpers' }
LmLayoutStudioPresenterTest >> graphEditorOf: aSelector [

	^ studio parametersTable roots first nestedEditors detect: [ :each | each parameter selector = aSelector ]
]

{ #category : 'helpers' }
LmLayoutStudioPresenterTest >> hoverFirstNode [

	BlEvent fireEvent: BlMouseEnterEvent new target: (studio previewBuilder elementFor: studio sampleGraph nodes first model)
]

{ #category : 'helpers' }
LmLayoutStudioPresenterTest >> isDimmed: anElement [

	^ anElement opacity < 1
]

{ #category : 'helpers' }
LmLayoutStudioPresenterTest >> lastNodeElement [

	^ studio previewBuilder elementFor: studio sampleGraph nodes last model
]

{ #category : 'running' }
LmLayoutStudioPresenterTest >> setUp [

	super setUp.
	studio := LmLayoutStudioPresenter new
]

{ #category : 'tests - preview' }
LmLayoutStudioPresenterTest >> testAddingANodeLaysOutFromTheDrawingBefore [

	| count |
	count := studio sampleGraph nodes size.
	studio addNodeButton click.
	self assert: studio sampleGraph nodes size equals: count + 1.
	self assert: (studio sampleGraph includesModel: #new1).
	self assert:
		(studio drawingTimeText matchesRegex: 'Laid out from the drawing before in \d+ ms; .*kept nodes moved .* pairs swapped')
]

{ #category : 'tests - preview' }
LmLayoutStudioPresenterTest >> testArrowheadsAreShownByDefault [

	studio selectLayoutClass: LmCircleLayout.
	self assert: (studio previewBuilder edgeElementFor: studio sampleGraph edges first) hasChildren
]

{ #category : 'tests - preview' }
LmLayoutStudioPresenterTest >> testArrowheadsCanBeTurnedOff [

	studio selectLayoutClass: LmCircleLayout.
	studio arrowheadsCheckBox state: false.
	self deny: (studio previewBuilder edgeElementFor: studio sampleGraph edges first) hasChildren
]

{ #category : 'tests - graph and boxes' }
LmLayoutStudioPresenterTest >> testBoxRowEditsTheLayoutAndThePaddingOfItsBox [

	studio selectSampleNamed: 'Nested boxes'.
	self assert: (self boxRow nestedEditors collect: [ :each | each parameter selector ] as: Array) equals: #( #layout #padding )
]

{ #category : 'tests - graph and boxes' }
LmLayoutStudioPresenterTest >> testChangingTheLayoutOfABoxDrawsAgain [

	| before |
	studio selectSampleNamed: 'Nested boxes'.
	before := studio previewElement.
	self boxRow nestedEditors first enter: LmGridLayout new.
	self assert: (studio sampleGraph nodeFor: 'Collections') layout class identicalTo: LmGridLayout.
	self deny: studio previewElement identicalTo: before
]

{ #category : 'tests - graph and boxes' }
LmLayoutStudioPresenterTest >> testChangingTheLayoutOfABoxShowsItsParameters [

	| layoutEditor |
	studio selectSampleNamed: 'Nested boxes'.
	layoutEditor := self boxRow nestedEditors first.
	layoutEditor enter: LmGridLayout new.
	self
		assert: ((studio parametersTable childrenFor: layoutEditor) collect: [ :each | each parameter selector ] as: Array)
		equals: (LmGridLayout parameters collect: [ :each | each selector ] as: Array)
]

{ #category : 'tests - graph and boxes' }
LmLayoutStudioPresenterTest >> testChoosingARoutingDrawsTheSampleWithIt [

	| before |
	before := studio previewElement.
	(self graphEditorOf: #routing) enter: #polyline.
	self assert: studio sampleGraph router class identicalTo: LmPolylineRouter.
	self deny: studio previewElement identicalTo: before
]

{ #category : 'as yet unclassified' }
LmLayoutStudioPresenterTest >> testChoosingAnotherLayoutKeepsTheSampleOfTheSameName [

	studio selectLayoutClass: LmForceLayout.
	studio selectSampleNamed: 'Grid'.
	studio selectLayoutClass: LmStressLayout.
	self assert: studio sampleList selectedItem name equals: 'Grid'
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testChoosingAnotherSampleUnpins [

	studio selectLayoutClass: LmSugiyamaLayout.
	studio selectSampleNamed: 'Package dependencies'.
	studio pinButton click.
	studio selectSampleNamed: 'Nested boxes'.
	self assert: studio pinnedResult isNil
]

{ #category : 'tests - preview' }
LmLayoutStudioPresenterTest >> testDraggingANodeMovesItAloneWithoutPanning [

	| preview node element other position otherPosition offset |
	studio selectLayoutClass: LmGridLayout.
	preview := studio previewPresenter blocElement.
	BlSpace simulate: preview during: [ ].
	node := studio sampleGraph nodes first.
	element := studio previewBuilder elementFor: node model.
	other := studio previewBuilder elementFor: studio sampleGraph nodes last model.
	position := element position.
	otherPosition := other position.
	offset := preview offset.
	BlSpace simulate: preview during: [ element eventSimulator dragBy: 30 @ 20 ].
	self assert: element position equals: position + (30 @ 20).
	self assert: other position equals: otherPosition.
	self assert: preview offset equals: offset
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

{ #category : 'tests - graph and boxes' }
LmLayoutStudioPresenterTest >> testFlatSampleHasNoBoxRows [

	self assert: studio parametersTable roots size equals: 2
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testFloatingLabelsCanBeTurnedOff [

	studio selectLayoutClass: LmGridLayout.
	studio floatingLabelsCheckBox state: false.
	self hoverFirstNode.
	self assert: (studio previewBuilder container childWithId: #lmFloatingLabel ifNone: [ nil ]) isNil
]

{ #category : 'tests - preview' }
LmLayoutStudioPresenterTest >> testHighlightCanBeTurnedOff [

	studio selectLayoutClass: LmGridLayout.
	studio highlightCheckBox state: false.
	self hoverFirstNode.
	self deny: (self isDimmed: self lastNodeElement)
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testHoveringANodeFloatsItsLabel [

	studio selectLayoutClass: LmGridLayout.
	self hoverFirstNode.
	self assert: (studio previewBuilder container childWithId: #lmFloatingLabel ifNone: [ nil ]) isNotNil
]

{ #category : 'as yet unclassified' }
LmLayoutStudioPresenterTest >> testKeepSettingsKeepsTheEditedParameters [

	studio selectLayoutClass: LmSugiyamaLayout.
	studio selectSampleNamed: 'State machine'.
	(studio editors detect: [ :each | each parameter selector = #layerGap ]) enter: 90.
	studio keepSettingsCheckBox state: true.
	studio selectSampleNamed: 'Package dependencies'.
	self assert: studio editedLayout layerGap equals: 90.
	self assert: studio sampleGraph layout identicalTo: studio editedLayout
]

{ #category : 'tests - layout list' }
LmLayoutStudioPresenterTest >> testLayoutListIsTitled [

	self assert: studio layoutListLabel label equals: 'Available layouts'
]

{ #category : 'tests - graph and boxes' }
LmLayoutStudioPresenterTest >> testLayoutRowIsNamedAfterTheEditedLayout [

	studio selectLayoutClass: LmGridLayout.
	self assert: studio parametersTable roots second labelText equals: 'Layout: Grid'
]

{ #category : 'tests - graph and boxes' }
LmLayoutStudioPresenterTest >> testLayoutRowOfTheNestedSampleIsThatOfTheTopLevel [

	studio selectSampleNamed: 'Nested boxes'.
	self assert: studio parametersTable roots second labelText equals: 'Layout: ' , studio sampleGraph layout class layoutName
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testMaximumLayerWidthNarrowsThePreview [

	| before |
	studio selectLayoutClass: LmSugiyamaLayout.
	studio selectSampleNamed: 'Large tree, layers wrapped'.
	(studio editors detect: [ :each | each parameter selector = #maximumLayerWidth ]) enter: 0.
	before := studio previewElement extent x.
	(studio editors detect: [ :each | each parameter selector = #maximumLayerWidth ]) enter: 800.
	self assert: studio editedLayout maximumLayerWidth equals: 800.
	self assert: studio previewElement extent x < before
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

{ #category : 'tests - graph and boxes' }
LmLayoutStudioPresenterTest >> testNestedSampleBoxesUseTheChosenLayout [

	studio selectLayoutClass: LmCircleLayout.
	studio selectSampleNamed: 'Nested boxes'.
	self assert: (studio sampleGraph nodeFor: 'Streams') layout class identicalTo: LmCircleLayout
]

{ #category : 'tests - graph and boxes' }
LmLayoutStudioPresenterTest >> testNestedSampleShowsOneRowPerBox [

	studio selectSampleNamed: 'Nested boxes'.
	self
		assert: ((studio parametersTable roots last: 3) collect: [ :each | each labelText ] as: Array)
		equals: #( 'Collections' 'Numbers' 'Streams' )
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testParametersTableListsTheEditors [

	studio selectLayoutClass: LmComponentsLayout.
	self assert: studio parametersTable roots second nestedEditors asArray equals: studio editors asArray
]

{ #category : 'tests - graph and boxes' }
LmLayoutStudioPresenterTest >> testParametersTableStartsWithTheGraphRow [

	| graphRow |
	graphRow := studio parametersTable roots first.
	self assert: graphRow labelText equals: 'Graph'.
	self
		assert: (graphRow nestedEditors collect: [ :each | each parameter selector ] as: Array)
		equals: #( #routing #parallelEnds #loopStyle #padding #edgeWeight #edgeMinimumLength )
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testPinningComparesTheLiveDrawingWithThePinnedOne [

	| pinned |
	studio selectLayoutClass: LmSugiyamaLayout.
	studio selectSampleNamed: 'Package dependencies'.
	pinned := studio previewBuilder result.
	studio pinButton click.
	self assert: studio pinnedResult identicalTo: pinned.
	self assert: studio pinButton label equals: 'Unpin'.
	studio selectLayoutClass: LmForceLayout.
	self assert: studio pinnedResult identicalTo: pinned.
	self assert: studio comparison first identicalTo: pinned.
	self assert: studio comparison second identicalTo: studio previewBuilder result.
	self assert: (studio comparisonLabel label beginsWith: 'Pinned SugiyamaLayout (left) vs ForceLayout (right): crossings ')
]

{ #category : 'tests - preview' }
LmLayoutStudioPresenterTest >> testPreviewHighlightsOnHover [

	studio selectLayoutClass: LmGridLayout.
	self hoverFirstNode.
	self assert: (self isDimmed: self lastNodeElement)
]

{ #category : 'tests - preview' }
LmLayoutStudioPresenterTest >> testPreviewIsShownInTheWindow [

	studio selectLayoutClass: LmGridLayout.
	self assert: studio previewPresenter blocElement contentElement identicalTo: studio previewElement
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testPreviewScrollsWithTheMouseWheel [

	| preview offset |
	studio selectLayoutClass: LmGridLayout.
	preview := studio previewPresenter blocElement.
	BlSpace simulate: preview during: [ ].
	offset := preview offset.
	BlSpace simulate: preview during: [ preview eventSimulator mouseWheelBy: 0 @ -1 ].
	self assert: preview offset y < offset y
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testPreviewZoomsWithTheMouseWheelAndControl [

	| preview scale |
	studio selectLayoutClass: LmGridLayout.
	preview := studio previewPresenter blocElement.
	BlSpace simulate: preview during: [ ].
	scale := preview scale.
	BlSpace simulate: preview during: [
		preview eventSimulator event: (BlMouseWheelEvent new
			 isTouch: false;
			 vector: (0 @ 1) asBlocVector;
			 position: preview extent / 2;
			 modifiers: (BlKeyModifiers
				  shift: false
				  ctrl: true
				  alt: false
				  cmd: false);
			 yourself) ].
	self assert: preview scale > scale
]

{ #category : 'tests - preview' }
LmLayoutStudioPresenterTest >> testRelayoutDrawsAnotherForceGraph [

	| centers |
	studio selectLayoutClass: LmForceLayout.
	centers := studio sampleGraph nodes collect: [ :each | (studio previewBuilder result boundsOf: each) center ].
	studio relayoutButton click.
	self deny: (studio sampleGraph nodes collect: [ :each | (studio previewBuilder result boundsOf: each) center ]) equals: centers
]

{ #category : 'tests - preview' }
LmLayoutStudioPresenterTest >> testRelayoutKeepsTheElementsAndLaysThemOutAgain [

	| element result |
	studio selectLayoutClass: LmForceLayout.
	element := studio previewElement.
	result := studio previewBuilder result.
	studio relayoutButton click.
	self assert: studio previewElement identicalTo: element.
	self deny: studio previewBuilder result identicalTo: result
]

{ #category : 'tests - preview' }
LmLayoutStudioPresenterTest >> testRelayoutPutsDraggedNodesBack [

	| preview element position |
	studio selectLayoutClass: LmGridLayout.
	preview := studio previewPresenter blocElement.
	BlSpace simulate: preview during: [ ].
	element := studio previewBuilder elementFor: studio sampleGraph nodes first model.
	position := element position.
	BlSpace simulate: preview during: [ element eventSimulator dragBy: 40 @ 0 ].
	BlSpace simulate: preview during: [ studio relayoutButton click ].
	self assert: element position equals: position
]

{ #category : 'tests - preview' }
LmLayoutStudioPresenterTest >> testRelayoutShowsItsTime [

	studio relayoutButton click.
	self assert: (studio drawingTimeText matchesRegex: 'Laid out again in \d+ ms; .*')
]

{ #category : 'tests - preview' }
LmLayoutStudioPresenterTest >> testRemovingANodeTakesOutTheNodeAddedLast [

	| count |
	count := studio sampleGraph nodes size.
	studio addNodeButton click.
	studio addNodeButton click.
	studio removeNodeButton click.
	self assert: studio sampleGraph nodes size equals: count + 1.
	self deny: (studio sampleGraph includesModel: #new2).
	studio removeNodeButton click.
	studio removeNodeButton click.
	self assert: studio sampleGraph nodes size equals: count
]

{ #category : 'as yet unclassified' }
LmLayoutStudioPresenterTest >> testSamplesAreThoseOfTheChosenLayout [

	studio selectLayoutClass: LmSugiyamaLayout.
	self
		assert: (studio sampleList items collect: [ :each | each name ] as: Set)
		equals: (LmSugiyamaLayout samples collect: [ :each | each name ] as: Set)
]

{ #category : 'tests - layout list' }
LmLayoutStudioPresenterTest >> testSearchingKeepsTheMatchingLayouts [

	studio layoutList filterInputPresenter text: 'tree'.
	self assert: studio layoutList items isNotEmpty.
	self assert: (studio layoutList items allSatisfy: [ :each | each layoutName asLowercase includesSubstring: 'tree' ]).
	self assert: studio layoutList items size < LmLayout namedLayoutClasses size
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
	self assert: studio sampleGraph nodes size equals: LmTreeMapLayout samples first graph nodes size.
	self assert: studio editedLayout identicalTo: studio sampleGraph layout.
	self assert: studio editedLayout extent equals: 900 @ 600
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testSelectingALayoutShowsOneEditorPerParameter [

	studio selectLayoutClass: LmGridLayout.
	self
		assert: (studio editors collect: [ :each | each parameter selector ] as: Array)
		equals: (LmGridLayout parameters collect: [ :each | each selector ] as: Array)
]

{ #category : 'as yet unclassified' }
LmLayoutStudioPresenterTest >> testSelectingASampleDrawsIt [

	| before |
	studio selectLayoutClass: LmGridLayout.
	before := studio previewElement.
	studio selectSampleNamed: 'Sixty boxes'.
	self deny: studio previewElement identicalTo: before.
	self assert: studio sampleGraph nodes size equals: 60
]

{ #category : 'as yet unclassified' }
LmLayoutStudioPresenterTest >> testSelectingASampleKeepsTheLayoutHiddenBySearch [

	studio selectLayoutClass: LmGridLayout.
	studio layoutList filterInputPresenter text: 'circle'.
	studio selectSampleNamed: 'Sixty boxes'.
	self assert: studio editedLayout class equals: LmGridLayout
]

{ #category : 'as yet unclassified' }
LmLayoutStudioPresenterTest >> testSelectingASampleTakesItsParameters [

	studio selectLayoutClass: LmSugiyamaLayout.
	studio selectSampleNamed: 'Tall node, layers compacted'.
	self assert: studio editedLayout compactsLayers
]

{ #category : 'as yet unclassified' }
LmLayoutStudioPresenterTest >> testSelectingAnotherSampleDropsTheEditedParameters [

	studio selectLayoutClass: LmSugiyamaLayout.
	studio selectSampleNamed: 'State machine'.
	(studio editors detect: [ :each | each parameter selector = #layerGap ]) enter: 90.
	studio selectSampleNamed: 'Package dependencies'.
	self assert: studio editedLayout layerGap equals: 40
]

{ #category : 'tests' }
LmLayoutStudioPresenterTest >> testUnpinningForgetsThePinnedDrawing [

	studio selectLayoutClass: LmSugiyamaLayout.
	studio pinButton click.
	studio pinButton click.
	self assert: studio pinnedResult isNil.
	self assert: studio comparison isNil.
	self assert: studio comparisonLabel label isEmpty.
	self assert: studio pinButton label equals: 'Pin'
]
